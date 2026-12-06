library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_sync_edge is
end tb_sync_edge;

architecture Behavioral of tb_sync_edge is
    signal clk, rst, async_in : STD_LOGIC := '0';
    signal sync_out, rise_edge, fall_edge : STD_LOGIC;
begin
    clk <= not clk after 5 ns; -- 100 MHz

    u_sync : entity work.sync_2ff
        port map (
            clk      => clk,
            rst      => rst,
            async_in => async_in,
            sync_out => sync_out
        );

    u_edge : entity work.edge_detector
        port map (
            clk       => clk,
            rst       => rst,
            sig_in    => sync_out,
            rise_edge => rise_edge,
            fall_edge => fall_edge
        );

    process
    begin
        rst <= '1'; wait for 25 ns;
        rst <= '0'; wait for 22 ns; -- Saat kenarina tam denk gelmeyen asenkron giris

        async_in <= '1'; wait for 80 ns;
        async_in <= '0'; wait for 60 ns;

        async_in <= '1'; wait for 45 ns;
        async_in <= '0'; wait for 50 ns;
        wait;
    end process;
end Behavioral;
