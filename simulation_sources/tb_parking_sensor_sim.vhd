library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_parking_sensor is
end tb_parking_sensor;

architecture sim of tb_parking_sensor is
    constant CLK_PERIOD : time := 10 ns; -- 100 MHz
    signal clk, rst, echo : std_logic := '0';
    signal trig, led_g, led_y, led_r, buzzer, lcd_rs, lcd_en : std_logic;
    signal seg      : std_logic_vector(6 downto 0);
    signal an       : std_logic_vector(3 downto 0);
    signal lcd_data : std_logic_vector(7 downto 0);
begin
    uut: entity work.parking_sensor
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
            lcd_rs   => lcd_rs,
            lcd_en   => lcd_en,
            seg      => seg,
            an       => an,
            lcd_data => lcd_data
        );

    clk <= not clk after CLK_PERIOD / 2;

    stim_proc: process
    begin
        -- Reset
        rst <= '1';
        wait for 50 ns;
        rst <= '0';

        -- 1. Olcum: 4 cm (DANGER)
        -- SIM_MODE=true iken 1 tick_1us = 5 clock = 50 ns
        -- 4 cm = 4 * 58 = 232 tick_1us -> 232 * 50 ns = 11600 ns
        wait until trig = '1';
        wait until trig = '0';
        wait for 100 ns;
        echo <= '1';
        wait for 11600 ns;
        echo <= '0';

        -- 2. Olcum: 12 cm (SAFE)
        -- 12 cm = 12 * 58 = 696 tick_1us -> 696 * 50 ns = 34800 ns
        wait until trig = '1';
        wait until trig = '0';
        wait for 100 ns;
        echo <= '1';
        wait for 34800 ns;
        echo <= '0';

        wait for 5000 ns;
        report "tb_parking_sensor tamamlandi." severity note;
        wait;
    end process;
end sim;
