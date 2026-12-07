library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_lcd_ctrl is
    -- Testbench entity has no ports
end tb_lcd_ctrl;

architecture Dataflow of tb_lcd_ctrl is

    -- Clock and accelerated simulation tick parameters
    constant CLK_PERIOD : time    := 10 ns; -- 100 MHz system clock
    constant TICK_DIV   : integer := 5;     -- Fast 1 kHz tick (every 50 ns) for simulation

    -- UUT (Unit Under Test) signals
    signal clk       : STD_LOGIC := '0';
    signal rst       : STD_LOGIC := '1';
    signal tick_1khz : STD_LOGIC := '0';
    signal hundreds  : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal tens      : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal ones      : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal lcd_rs    : STD_LOGIC;
    signal lcd_en    : STD_LOGIC;
    signal lcd_data  : STD_LOGIC_VECTOR(7 downto 0);

    -- Simulation control flag
    signal sim_done  : boolean := false;

    -- Helper function to format an 8-bit vector as a 2-digit hex string (VHDL-93 safe)
    function to_hex2(slv : STD_LOGIC_VECTOR(7 downto 0)) return string is
        constant HEX_CHARS : string(1 to 16) := "0123456789ABCDEF";
        variable hi_nib    : integer;
        variable lo_nib    : integer;
        variable res       : string(1 to 2);
    begin
        hi_nib := to_integer(unsigned(slv(7 downto 4)));
        lo_nib := to_integer(unsigned(slv(3 downto 0)));
        res(1) := HEX_CHARS(hi_nib + 1);
        res(2) := HEX_CHARS(lo_nib + 1);
        return res;
    end function;

begin

    -- =========================================================================
    -- 1. INSTANTIATE UNIT UNDER TEST (lcd_ctrl)
    -- =========================================================================
    uut: entity work.lcd_ctrl
        generic map (
            DANGER_MAX_CM  => 5,
            CAUTION_MAX_CM => 10,
            SAFE_MAX_CM    => 15
        )
        port map (
            clk       => clk,
            rst       => rst,
            tick_1khz => tick_1khz,
            hundreds  => hundreds,
            tens      => tens,
            ones      => ones,
            lcd_rs    => lcd_rs,
            lcd_en    => lcd_en,
            lcd_data  => lcd_data
        );

    -- =========================================================================
    -- 2. 100 MHz SYSTEM CLOCK GENERATOR
    -- =========================================================================
    clk_proc: process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    -- =========================================================================
    -- 3. ACCELERATED SINGLE-CYCLE tick_1khz PULSE GENERATOR
    -- =========================================================================
    tick_proc: process
    begin
        tick_1khz <= '0';
        wait until rst = '0';
        while not sim_done loop
            for i in 1 to (TICK_DIV - 1) loop
                wait until rising_edge(clk);
                tick_1khz <= '0';
            end loop;
            wait until rising_edge(clk);
            tick_1khz <= '1';
        end loop;
        tick_1khz <= '0';
        wait;
    end process;

    -- =========================================================================
    -- 4. STIMULUS PROCESS: Test DANGER, CAUTION, SAFE, and ERROR cases
    -- =========================================================================
    stim_proc: process
        -- Helper procedure to wait for a given number of tick_1khz pulses
        procedure wait_ticks(n : integer) is
        begin
            for i in 1 to n loop
                wait until rising_edge(clk) and tick_1khz = '1';
            end loop;
        end procedure;
    begin
        -- Initial state: Case 1 - DANGER (003 cm -> "00.03 m" / "DANGER")
        rst      <= '1';
        hundreds <= std_logic_vector(to_unsigned(0, 4));
        tens     <= std_logic_vector(to_unsigned(0, 4));
        ones     <= std_logic_vector(to_unsigned(3, 4));
        wait for 50 ns;

        -- Release reset (Init = 35 ticks, 1 full LCD frame = 102 ticks)
        rst <= '0';
        wait_ticks(135); -- Wait until near the end of Frame 1

        -- Case 2 - CAUTION (008 cm -> "00.08 m" / "CAUTION")
        hundreds <= std_logic_vector(to_unsigned(0, 4));
        tens     <= std_logic_vector(to_unsigned(0, 4));
        ones     <= std_logic_vector(to_unsigned(8, 4));
        wait_ticks(102); -- Wait 1 full frame

        -- Case 3 - SAFE (014 cm -> "00.14 m" / "SAFE")
        hundreds <= std_logic_vector(to_unsigned(0, 4));
        tens     <= std_logic_vector(to_unsigned(1, 4));
        ones     <= std_logic_vector(to_unsigned(4, 4));
        wait_ticks(102); -- Wait 1 full frame

        -- Case 4 - ERROR: Out of range > 15 cm (025 cm -> "--.-- m" / "ERROR")
        hundreds <= std_logic_vector(to_unsigned(0, 4));
        tens     <= std_logic_vector(to_unsigned(2, 4));
        ones     <= std_logic_vector(to_unsigned(5, 4));
        wait_ticks(102); -- Wait 1 full frame

        -- Case 5 - ERROR: Invalid BCD digit > 9 (hundreds = 10 -> "--.-- m" / "ERROR")
        hundreds <= "1010";
        tens     <= std_logic_vector(to_unsigned(0, 4));
        ones     <= std_logic_vector(to_unsigned(5, 4));
        wait_ticks(110); -- Wait for final frame to finish printing

        report "=== SIMULATION COMPLETED SUCCESSFULLY ===" severity note;
        sim_done <= true;
        wait;
    end process;

    -- =========================================================================
    -- 5. VIRTUAL HD44780 LCD MONITOR (Prints screen frames to Tcl Console)
    -- =========================================================================
    lcd_monitor: process(lcd_en)
        variable line1    : string(1 to 16) := (others => ' ');
        variable line2    : string(1 to 16) := (others => ' ');
        variable cur_line : integer range 1 to 2  := 1;
        variable col_idx  : integer range 1 to 17 := 1;
        variable frame_no : integer := 0;
        variable ch_code  : integer;
    begin
        -- HD44780 latches lcd_rs and lcd_data on the falling edge of lcd_en
        if falling_edge(lcd_en) then
            if lcd_rs = '0' then
                -- Command byte
                if lcd_data = x"80" then
                    cur_line := 1;
                    col_idx  := 1;
                elsif lcd_data = x"C0" then
                    cur_line := 2;
                    col_idx  := 1;
                else
                    report "LCD CMD: 0x" & to_hex2(lcd_data) severity note;
                end if;
            else
                -- Data byte (ASCII character)
                ch_code := to_integer(unsigned(lcd_data));
                if col_idx <= 16 then
                    if cur_line = 1 then
                        line1(col_idx) := character'val(ch_code);
                    else
                        line2(col_idx) := character'val(ch_code);
                    end if;
                    col_idx := col_idx + 1;
                end if;

                -- Print complete 16x2 frame once Line 2 column 16 is written
                if cur_line = 2 and col_idx = 17 then
                    frame_no := frame_no + 1;
                    report "------------------------------------" severity note;
                    report "LCD FRAME #" & integer'image(frame_no) & " @ " & time'image(now) severity note;
                    report "  Line 1: [" & line1 & "]" severity note;
                    report "  Line 2: [" & line2 & "]" severity note;
                end if;
            end if;
        end if;
    end process;

end Dataflow;
