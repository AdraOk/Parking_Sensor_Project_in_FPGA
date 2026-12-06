library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_clock_divider is
end tb_clock_divider;

architecture Behavioral of tb_clock_divider is
    signal clk, rst : STD_LOGIC := '0';
    signal tick_1us, tick_1khz, blink_clk, buz_low_clk, buz_high_clk : STD_LOGIC;
begin
    clk <= not clk after 5 ns; -- 100 MHz

    dut : entity work.clock_divider
        generic map (SIM_MODE => true)
        port map (
            clk          => clk,
            rst          => rst,
            tick_1us     => tick_1us,
            tick_1khz    => tick_1khz,
            blink_clk    => blink_clk,
            buz_low_clk  => buz_low_clk,
            buz_high_clk => buz_high_clk
        );

    process
    begin
        rst <= '1'; wait for 30 ns;
        rst <= '0';
        wait for 1000 ns; -- Tum saat ve tick darbelerini gozlemle
        wait;
    end process;
end Behavioral;
