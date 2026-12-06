library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- 4-digit 7-segment display controller for Basys 3 (active-low)
entity seven_seg_ctrl is
    generic (
        REFRESH_BIT_MSB : integer := 19 -- 19 for 100 MHz hardware (~95 Hz), lower (e.g., 3) for simulation
    );
    port (
        clk          : in  STD_LOGIC;                     -- 100 MHz system clock
        rst          : in  STD_LOGIC;                     -- Active-high synchronous reset
        digit3       : in  STD_LOGIC_VECTOR(3 downto 0);  -- Leftmost digit (BCD)
        digit2       : in  STD_LOGIC_VECTOR(3 downto 0);  -- Hundreds digit (BCD)
        digit1       : in  STD_LOGIC_VECTOR(3 downto 0);  -- Tens digit (BCD)
        digit0       : in  STD_LOGIC_VECTOR(3 downto 0);  -- Rightmost digit (BCD)
        dp_en        : in  STD_LOGIC_VECTOR(3 downto 0);  -- Decimal point enable per digit (active-high)
        out_of_range : in  STD_LOGIC;                     -- Displays "----" when '1'
        seg          : out STD_LOGIC_VECTOR(6 downto 0);  -- Cathodes: seg(6)=CG .. seg(0)=CA (active-low)
        dp           : out STD_LOGIC;                     -- Decimal point (active-low)
        an           : out STD_LOGIC_VECTOR(3 downto 0)   -- Digit anodes (active-low)
    );
end entity seven_seg_ctrl;

architecture RTL of seven_seg_ctrl is
    signal refresh_cnt : unsigned(REFRESH_BIT_MSB downto 0) := (others => '0');
    signal digit_sel   : STD_LOGIC_VECTOR(1 downto 0);
    signal current_bcd : STD_LOGIC_VECTOR(3 downto 0);
    signal current_dp  : STD_LOGIC;
begin

    -- Refresh counter for time-multiplexing the 4 digits
    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                refresh_cnt <= (others => '0');
            else
                refresh_cnt <= refresh_cnt + 1;
            end if;
        end if;
    end process;

    -- Use top 2 bits to cycle through digits 0 to 3
    digit_sel <= std_logic_vector(refresh_cnt(REFRESH_BIT_MSB downto REFRESH_BIT_MSB - 1));

    -- Select active anode, corresponding BCD digit, and decimal point
    process(digit_sel, digit0, digit1, digit2, digit3, dp_en, out_of_range)
    begin
        case digit_sel is
            when "00" =>
                an          <= "1110"; -- AN0
                current_bcd <= digit0;
                current_dp  <= dp_en(0);
            when "01" =>
                an          <= "1101"; -- AN1
                current_bcd <= digit1;
                current_dp  <= dp_en(1);
            when "10" =>
                an          <= "1011"; -- AN2
                current_bcd <= digit2;
                current_dp  <= dp_en(2);
            when others =>
                an          <= "0111"; -- AN3
                current_bcd <= digit3;
                current_dp  <= dp_en(3);
        end case;

        -- Override display with dashes if distance is out of range
        if out_of_range = '1' then
            current_bcd <= "1010";
            current_dp  <= '0';
        end if;
    end process;

    -- Invert DP for active-low output
    dp <= not current_dp;

    -- Active-low BCD to 7-segment decoder (gfedcba, '0' = ON)
    process(current_bcd)
    begin
        case current_bcd is
            when "0000" => seg <= "1000000"; -- 0
            when "0001" => seg <= "1111001"; -- 1
            when "0010" => seg <= "0100100"; -- 2
            when "0011" => seg <= "0110000"; -- 3
            when "0100" => seg <= "0011001"; -- 4
            when "0101" => seg <= "0010010"; -- 5
            when "0110" => seg <= "0000010"; -- 6
            when "0111" => seg <= "1111000"; -- 7
            when "1000" => seg <= "0000000"; -- 8
            when "1001" => seg <= "0010000"; -- 9
            when "1010" => seg <= "0111111"; -- '-' (out of range)
            when others => seg <= "1111111"; -- Blank (e.g., "1111")
        end case;
    end process;

end architecture RTL;
