library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity led_buzzer_ctrl is
    Port (
        distance_cm  : in  STD_LOGIC_VECTOR(8 downto 0);
        blink_clk    : in  STD_LOGIC;
        buz_low_clk  : in  STD_LOGIC;
        buz_high_clk : in  STD_LOGIC;
        led_g        : out STD_LOGIC;
        led_y        : out STD_LOGIC;
        led_r        : out STD_LOGIC;
        buzzer       : out STD_LOGIC
    );
end led_buzzer_ctrl;

architecture Behavioral of led_buzzer_ctrl is
    signal zone : STD_LOGIC_VECTOR(1 downto 0);
    signal dist : unsigned(8 downto 0);
begin
    dist <= unsigned(distance_cm);

    process(dist)
    begin
        if dist > 15 then
            zone <= "00";
        elsif dist >= 10 then
            zone <= "01"; 
        elsif dist >= 5 then
            zone <= "10"; 
        else
            zone <= "11"; 
        end if;
    end process;

    process(zone, blink_clk, buz_low_clk, buz_high_clk)
    begin
        led_g  <= '0';
        led_y  <= '0';
        led_r  <= '0';
        buzzer <= '0';

        case zone is
            when "01" => 
                led_g  <= '1';
            when "10" => 
                led_y  <= blink_clk;
                buzzer <= buz_low_clk;
            when "11" => 
                led_r  <= blink_clk;
                buzzer <= buz_high_clk;
            when others => 
                null;
        end case;
    end process;
end Behavioral;
