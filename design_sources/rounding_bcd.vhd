library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Converts raw distance (in 0.1 cm / mm) to BCD, rounds to nearest integer cm,
-- and selects raw vs. rounded output for the 7-segment display.
entity rounding_bcd is
    port (
        clk          : in  STD_LOGIC;                     -- 100 MHz system clock
        rst          : in  STD_LOGIC;                     -- Active-high synchronous reset
        distance_mm  : in  STD_LOGIC_VECTOR(11 downto 0); -- Raw distance in 0.1 cm steps (e.g., 124 = 12.4 cm)
        show_raw     : in  STD_LOGIC;                     -- MUX select: '0' = rounded cm, '1' = raw (with 0.1 cm)
        digit3       : out STD_LOGIC_VECTOR(3 downto 0);  -- Leftmost BCD digit (to seven_seg_ctrl)
        digit2       : out STD_LOGIC_VECTOR(3 downto 0);  -- Hundreds / tens BCD digit
        digit1       : out STD_LOGIC_VECTOR(3 downto 0);  -- Tens / ones BCD digit
        digit0       : out STD_LOGIC_VECTOR(3 downto 0);  -- Rightmost BCD digit
        dp_en        : out STD_LOGIC_VECTOR(3 downto 0);  -- Decimal point mask (to seven_seg_ctrl)
        out_of_range : out STD_LOGIC;                     -- '1' if outside 2.0 - 400.0 cm valid range
        rounded_cm   : out STD_LOGIC_VECTOR(8 downto 0)   -- Rounded integer distance in cm (0..400, for LED/buzzer)
    );
end entity rounding_bcd;

architecture RTL of rounding_bcd is
    constant BLANK_DIGIT : STD_LOGIC_VECTOR(3 downto 0) := "1111";
begin

    process(clk)
        variable dist_u    : unsigned(11 downto 0);
        variable bin       : unsigned(11 downto 0);
        variable bcd       : unsigned(15 downto 0);
        variable raw_h     : unsigned(3 downto 0);
        variable raw_t     : unsigned(3 downto 0);
        variable raw_o     : unsigned(3 downto 0);
        variable raw_tenth : unsigned(3 downto 0);
        variable rnd_h     : unsigned(3 downto 0);
        variable rnd_t     : unsigned(3 downto 0);
        variable rnd_o     : unsigned(3 downto 0);
        variable h9        : unsigned(8 downto 0);
        variable t9        : unsigned(8 downto 0);
        variable o9        : unsigned(8 downto 0);
        variable rnd_cm_u  : unsigned(8 downto 0);
    begin
        if rising_edge(clk) then
            if rst = '1' then
                digit3       <= BLANK_DIGIT;
                digit2       <= BLANK_DIGIT;
                digit1       <= BLANK_DIGIT;
                digit0       <= BLANK_DIGIT;
                dp_en        <= "0000";
                out_of_range <= '0';
                rounded_cm   <= (others => '0');
            else
                dist_u := unsigned(distance_mm);

                -- 1) Binary to BCD conversion (Double Dabble / Shift-Add-3, no hardware division)
                bcd := (others => '0');
                bin := dist_u;
                for i in 0 to 11 loop
                    if bcd(3 downto 0) >= 5 then
                        bcd(3 downto 0) := bcd(3 downto 0) + 3;
                    end if;
                    if bcd(7 downto 4) >= 5 then
                        bcd(7 downto 4) := bcd(7 downto 4) + 3;
                    end if;
                    if bcd(11 downto 8) >= 5 then
                        bcd(11 downto 8) := bcd(11 downto 8) + 3;
                    end if;
                    if bcd(15 downto 12) >= 5 then
                        bcd(15 downto 12) := bcd(15 downto 12) + 3;
                    end if;
                    bcd := bcd(14 downto 0) & bin(11);
                    bin := bin(10 downto 0) & '0';
                end loop;

                raw_h     := bcd(15 downto 12); -- Hundreds (cm)
                raw_t     := bcd(11 downto 8);  -- Tens (cm)
                raw_o     := bcd(7 downto 4);   -- Ones (cm)
                raw_tenth := bcd(3 downto 0);   -- Tenths (0.1 cm)

                -- 2) Round to nearest integer cm (round up if tenths >= 5)
                rnd_h := raw_h;
                rnd_t := raw_t;
                rnd_o := raw_o;
                if raw_tenth >= 5 then
                    if rnd_o = 9 then
                        rnd_o := "0000";
                        if rnd_t = 9 then
                            rnd_t := "0000";
                            rnd_h := rnd_h + 1;
                        else
                            rnd_t := rnd_t + 1;
                        end if;
                    else
                        rnd_o := rnd_o + 1;
                    end if;
                end if;

                -- 3) Reconstruct binary rounded cm without hardware multipliers (100*h + 10*t + o)
                h9 := resize(rnd_h, 9);
                t9 := resize(rnd_t, 9);
                o9 := resize(rnd_o, 9);
                rnd_cm_u := (shift_left(h9, 6) + shift_left(h9, 5) + shift_left(h9, 2))
                          + (shift_left(t9, 3) + shift_left(t9, 1))
                          + o9;
                rounded_cm <= std_logic_vector(rnd_cm_u);

                -- 4) Valid sensor range check (2.0 cm to 400.0 cm)
                if dist_u < 20 or dist_u > 4000 then
                    out_of_range <= '1';
                else
                    out_of_range <= '0';
                end if;

                -- 5) MUX between raw (XXX.X) and rounded (XXX) display with leading-zero blanking
                if show_raw = '1' then
                    dp_en  <= "0010"; -- Enable decimal point on digit1
                    digit0 <= std_logic_vector(raw_tenth);
                    digit1 <= std_logic_vector(raw_o);
                    if raw_h = 0 then
                        digit3 <= BLANK_DIGIT;
                        if raw_t = 0 then
                            digit2 <= BLANK_DIGIT;
                        else
                            digit2 <= std_logic_vector(raw_t);
                        end if;
                    else
                        digit3 <= std_logic_vector(raw_h);
                        digit2 <= std_logic_vector(raw_t);
                    end if;
                else
                    dp_en  <= "0000";
                    digit3 <= BLANK_DIGIT;
                    digit0 <= std_logic_vector(rnd_o);
                    if rnd_h = 0 then
                        digit2 <= BLANK_DIGIT;
                        if rnd_t = 0 then
                            digit1 <= BLANK_DIGIT;
                        else
                            digit1 <= std_logic_vector(rnd_t);
                        end if;
                    else
                        digit2 <= std_logic_vector(rnd_h);
                        digit1 <= std_logic_vector(rnd_t);
                    end if;
                end if;
            end if;
        end if;
    end process;

end architecture RTL;
