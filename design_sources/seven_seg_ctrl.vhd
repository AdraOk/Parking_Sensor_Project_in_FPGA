library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- 4-digit active-low 7-segment display controller for Basys 3
entity seven_seg_ctrl is
    port (
        clk       : in  STD_LOGIC;                    -- 100 MHz system clock
        rst       : in  STD_LOGIC;                    -- Active-high asynchronous reset
        tick_1khz : in  STD_LOGIC;                    -- 1 kHz digit refresh enable pulse
        bcd_h     : in  STD_LOGIC_VECTOR(3 downto 0); -- Hundreds BCD digit
        bcd_t     : in  STD_LOGIC_VECTOR(3 downto 0); -- Tens BCD digit
        bcd_o     : in  STD_LOGIC_VECTOR(3 downto 0); -- Ones BCD digit
        seg       : out STD_LOGIC_VECTOR(6 downto 0); -- Cathodes: seg(6)=CG .. seg(0)=CA (active-low)
        an        : out STD_LOGIC_VECTOR(3 downto 0)  -- Digit anodes (active-low)
    );
end entity seven_seg_ctrl;

architecture RTL of seven_seg_ctrl is
    signal digit_sel   : unsigned(1 downto 0) := (others => '0');
    signal current_bcd : STD_LOGIC_VECTOR(3 downto 0);
begin

    -- Cycle through the 4 digits on each 1 kHz refresh pulse
    process(clk, rst)
    begin
        if rst = '1' then
            digit_sel <= (others => '0');
        elsif rising_edge(clk) then
            if tick_1khz = '1' then
                digit_sel <= digit_sel + 1;
            end if;
        end if;
    end process;

    -- Select active anode and BCD digit with leading-zero blanking
    process(digit_sel, bcd_h, bcd_t, bcd_o)
    begin
        case digit_sel is
            when "00" =>
                an          <= "1110"; -- AN0 (ones)
                current_bcd <= bcd_o;
            when "01" =>
                an          <= "1101"; -- AN1 (tens)
                if bcd_h = "0000" and bcd_t = "0000" then
                    current_bcd <= "1111";
                else
                    current_bcd <= bcd_t;
                end if;
            when "10" =>
                an          <= "1011"; -- AN2 (hundreds)
                if bcd_h = "0000" then
                    current_bcd <= "1111";
                else
                    current_bcd <= bcd_h;
                end if;
            when others =>
                an          <= "0111"; -- AN3 (unused, kept blank)
                current_bcd <= "1111";
        end case;
    end process;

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
            when others => seg <= "1111111"; -- Blank
        end case;
    end process;

end architecture RTL;
