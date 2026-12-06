library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd_ctrl is
    Generic (
        -- Distance thresholds in cm (match led_buzzer_ctrl.vhd)
        DANGER_MAX_CM  : integer := 5;  -- 0 to 5 cm: DANGER
        CAUTION_MAX_CM : integer := 10; -- 6 to 10 cm: CAUTION
        SAFE_MAX_CM    : integer := 15  -- 11 to 15 cm: SAFE (> 15 cm: ERROR)
    );
    Port (
        clk      : in  STD_LOGIC;                    -- 100 MHz system clock
        rst      : in  STD_LOGIC;                    -- Active-high asynchronous reset
        tick_1khz: in  STD_LOGIC;                    -- 1 kHz (1 ms) enable pulse
        hundreds : in  STD_LOGIC_VECTOR(3 downto 0); -- BCD hundreds digit (cm -> m integer)
        tens     : in  STD_LOGIC_VECTOR(3 downto 0); -- BCD tens digit (cm -> 0.1 m)
        ones     : in  STD_LOGIC_VECTOR(3 downto 0); -- BCD ones digit (cm -> 0.01 m)
        lcd_rs   : out STD_LOGIC;                    -- Register Select (0: Cmd, 1: Data)
        lcd_en   : out STD_LOGIC;                    -- Enable strobe
        lcd_data : out STD_LOGIC_VECTOR(7 downto 0)  -- 8-bit ASCII/Command bus
    );
end lcd_ctrl;

architecture Dataflow of lcd_ctrl is

    -- Helper function to convert a VHDL character literal to 8-bit ASCII
    function to_ascii(c : character) return STD_LOGIC_VECTOR is
    begin
        return std_logic_vector(to_unsigned(character'pos(c), 8));
    end function;

    -- Timing & Sequencer registers (Q outputs)
    signal wait_cnt : integer range 0 to 19 := 0; -- 20 ms power-on wait counter
    signal phase    : integer range 0 to 2  := 0; -- 0: Setup, 1: EN High, 2: Hold
    signal step_idx : integer range 0 to 39 := 0; -- 0: Wait, 1-5: Init, 6-39: Refresh

    -- Frame snapshot registers (prevents digit tearing mid-refresh)
    signal lat_hun, lat_ten, lat_one : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');

    -- Glitch-free output registers
    signal s_rs   : STD_LOGIC := '0';
    signal s_en   : STD_LOGIC := '0';
    signal s_data : STD_LOGIC_VECTOR(7 downto 0) := (others => '0');

    -- Dataflow internal wires (Combinational logic)
    signal next_wait     : integer range 0 to 19;
    signal next_phase    : integer range 0 to 2;
    signal next_step     : integer range 0 to 39;
    signal pwr_wait_done : STD_LOGIC;
    signal byte_done     : STD_LOGIC;
    signal frame_start   : STD_LOGIC;

    signal next_lat_hun, next_lat_ten, next_lat_one : STD_LOGIC_VECTOR(3 downto 0);

    -- Distance & Status evaluation wires
    signal u_hun, u_ten, u_one : unsigned(3 downto 0);
    signal dist_cm_u           : unsigned(10 downto 0);
    signal is_error            : STD_LOGIC;
    signal is_danger           : STD_LOGIC;
    signal is_caution          : STD_LOGIC;

    -- ASCII & Character MUX wires
    signal d_int_hi, d_int_lo, d_dec_hi, d_dec_lo : STD_LOGIC_VECTOR(7 downto 0);
    signal status_str        : string(1 to 8);
    signal str_idx           : integer range 1 to 8;
    signal status_char_ascii : STD_LOGIC_VECTOR(7 downto 0);

    signal next_rs   : STD_LOGIC;
    signal next_en   : STD_LOGIC;
    signal next_data : STD_LOGIC_VECTOR(7 downto 0);

begin
                                            
    -- 1. FRAME SNAPSHOT LOGIC: Latch BCD digits at the start of each refresh
    frame_start  <= '1' when (step_idx = 6 and phase = 0 and tick_1khz = '1') else '0';
    next_lat_hun <= hundreds when frame_start = '1' else lat_hun;
    next_lat_ten <= tens     when frame_start = '1' else lat_ten;
    next_lat_one <= ones     when frame_start = '1' else lat_one;

    -- 2. DISTANCE & STATUS COMPARATORS
    --    0..5 cm: DANGER | 6..10 cm: CAUTION | 11..15 cm: SAFE | >15 cm: ERROR
    u_hun <= unsigned(lat_hun);
    u_ten <= unsigned(lat_ten);
    u_one <= unsigned(lat_one);

    -- Reconstruct total cm from BCD (max 999 fits in 11-bit unsigned)
    dist_cm_u <= (u_hun * to_unsigned(100, 7))
               + resize(u_ten * to_unsigned(10, 4), 11)
               + resize(u_one, 11);

    -- Error if any BCD digit > 9 or distance exceeds SAFE_MAX_CM (15 cm)
    is_error <= '1' when (u_hun > 9 or u_ten > 9 or u_one > 9 or
                          dist_cm_u > to_unsigned(SAFE_MAX_CM, 11)) else '0';

    is_danger  <= '1' when (is_error = '0' and
                            dist_cm_u <= to_unsigned(DANGER_MAX_CM, 11)) else '0';

    is_caution <= '1' when (is_error = '0' and is_danger = '0' and
                            dist_cm_u <= to_unsigned(CAUTION_MAX_CM, 11)) else '0';

    -- 8-character status string MUX (Line 2, columns 8..15)
    status_str <= "ERROR   " when is_error   = '1' else
                  "DANGER  " when is_danger  = '1' else
                  "CAUTION " when is_caution = '1' else
                  "SAFE    ";

    -- Safe bounds-checked index into status_str for steps 32..39
    str_idx           <= (step_idx - 31) when (step_idx >= 32 and step_idx <= 39) else 1;
    status_char_ascii <= to_ascii(status_str(str_idx));

    -- 3. BCD-TO-ASCII CONVERSION (Format: XX.XX m, or --.-- m on error)
    --    ASCII '0'..'9' is 0x30 + BCD = "0011" & bcd_digit
    d_int_hi <= to_ascii('-')     when is_error = '1' else to_ascii('0');
    d_int_lo <= to_ascii('-')     when is_error = '1' else ("0011" & lat_hun);
    d_dec_hi <= to_ascii('-')     when is_error = '1' else ("0011" & lat_ten);
    d_dec_lo <= to_ascii('-')     when is_error = '1' else ("0011" & lat_one);

    -- 4. LCD SEQUENCER NEXT-STATE LOGIC (Driven by 1 ms tick_1khz)
    pwr_wait_done <= '1' when (step_idx = 0 and wait_cnt = 19) else '0';
    byte_done     <= '1' when (step_idx > 0 and phase = 2)     else '0';

    next_wait <= wait_cnt     when tick_1khz = '0' else
                 0            when (step_idx /= 0 or pwr_wait_done = '1') else
                 wait_cnt + 1;

    next_phase <= phase     when tick_1khz = '0' else
                  0         when (step_idx = 0 or phase = 2) else
                  phase + 1;

    next_step <= step_idx     when tick_1khz = '0' else
                 1            when pwr_wait_done = '1' else
                 6            when (step_idx = 39 and phase = 2) else
                 step_idx + 1 when byte_done = '1' else
                 step_idx;

    -- 5. COMMAND & CHARACTER DATA MUX (HD44780 8-bit Protocol)
    next_rs <= '1' when ((step_idx >= 7  and step_idx <= 22) or
                         (step_idx >= 24 and step_idx <= 39)) else '0';

    next_en <= '1' when (step_idx > 0 and phase = 1) else '0';

    with step_idx select
        next_data <=
            -- Initialization sequence (Steps 1..5)
            x"38"             when 1,  -- Function Set: 8-bit, 2-line, 5x8 font
            x"38"             when 2,  -- Repeat Function Set for reliable startup
            x"0C"             when 3,  -- Display ON, Cursor OFF, Blink OFF
            x"01"             when 4,  -- Clear Display (2 ms gap before next EN)
            x"06"             when 5,  -- Entry Mode: Increment cursor, no shift

            -- Line 1: "Dist: XX.XX m   " (Steps 6..22)
            x"80"             when 6,  -- Set DDRAM address to Line 1, Col 0
            to_ascii('D')     when 7,
            to_ascii('i')     when 8,
            to_ascii('s')     when 9,
            to_ascii('t')     when 10,
            to_ascii(':')     when 11,
            to_ascii(' ')     when 12,
            d_int_hi          when 13, -- Integer tens digit ('0' or '-')
            d_int_lo          when 14, -- Integer ones digit (hundreds cm or '-')
            to_ascii('.')     when 15, -- Decimal point
            d_dec_hi          when 16, -- Fractional tenths (tens cm or '-')
            d_dec_lo          when 17, -- Fractional hundredths (ones cm or '-')
            to_ascii(' ')     when 18,
            to_ascii('m')     when 19,
            to_ascii(' ')     when 20,
            to_ascii(' ')     when 21,
            to_ascii(' ')     when 22,

            -- Line 2: "Status: XXXXXXXX" (Steps 23..39)
            x"C0"             when 23, -- Set DDRAM address to Line 2, Col 0
            to_ascii('S')     when 24,
            to_ascii('t')     when 25,
            to_ascii('a')     when 26,
            to_ascii('t')     when 27,
            to_ascii('u')     when 28,
            to_ascii('s')     when 29,
            to_ascii(':')     when 30,
            to_ascii(' ')     when 31,
            status_char_ascii when 32 | 33 | 34 | 35 | 36 | 37 | 38 | 39,
            x"20"             when others;

    -- =========================================================================
    -- 6. REGISTER BANK (Pure D Flip-Flops - no combinational logic inside)
    -- =========================================================================
    reg_bank: process(clk, rst)
    begin
        if rst = '1' then
            wait_cnt <= 0;
            phase    <= 0;
            step_idx <= 0;
            lat_hun  <= (others => '0');
            lat_ten  <= (others => '0');
            lat_one  <= (others => '0');
            s_rs     <= '0';
            s_en     <= '0';
            s_data   <= (others => '0');
        elsif rising_edge(clk) then
            wait_cnt <= next_wait;
            phase    <= next_phase;
            step_idx <= next_step;
            lat_hun  <= next_lat_hun;
            lat_ten  <= next_lat_ten;
            lat_one  <= next_lat_one;
            s_rs     <= next_rs;
            s_en     <= next_en;
            s_data   <= next_data;
        end if;
    end process;

    -- =========================================================================
    -- 7. OUTPUT ASSIGNMENTS
    -- =========================================================================
    lcd_rs   <= s_rs;
    lcd_en   <= s_en;
    lcd_data <= s_data;

end Dataflow;
