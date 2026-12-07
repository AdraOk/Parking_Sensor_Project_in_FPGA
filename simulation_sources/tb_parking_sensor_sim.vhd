library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity sim is
end sim;

architecture behavioral of tb_parking_sensor is
    signal clk, rst, echo : std_logic := '0';
    signal trig, led_g, led_y, led_r, buzzer : std_logic;
    signal lcd_rs, lcd_en : std_logic;
    signal seg : std_logic_vector(6 downto 0);
    signal an  : std_logic_vector(3 downto 0);
    signal lcd_data : std_logic_vector(7 downto 0);
begin
    clk <= not clk after 5 ns;

    dut : entity work.parking_sensor
        generic map (SIM_MODE => true)
        port map (
            clk      => clk,
            rst      => rst,
            echo     => echo,
            trig     => trig,
            led_g    => led_g,
            led_y    => led_y,
            led_r    => led_r,
            buzzer   => buzzer,
            seg      => seg,
            an       => an,
            lcd_rs   => lcd_rs,
            lcd_en   => lcd_en,
            lcd_data => lcd_data
        );

    process
    begin
        rst <= '1';
        wait for 30 ns;
        rst <= '0';

        wait until trig = '0'; -- SAFE (~12 cm)
        wait for 40 ns;
        echo <= '1';
        wait for 960 ns;
        echo <= '0';

        wait until trig = '0'; -- CAUTION (~6 cm)
        wait for 40 ns;
        echo <= '1';
        wait for 500 ns;
        echo <= '0';

        wait until trig = '0'; -- DANGER (~3 cm)
        wait for 40 ns;
        echo <= '1';
        wait for 240 ns;
        echo <= '0';

        wait for 1000 ns;
        wait;
    end process;
end behavioral;
