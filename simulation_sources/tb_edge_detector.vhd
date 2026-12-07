library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_edge_detector is
end tb_edge_detector;

architecture Behavioral of tb_edge_detector is
    constant CLK_PERIOD : time := 10 ns;

    signal clk      : std_logic := '0';
    signal rst      : std_logic := '0';
    signal echo_s   : std_logic := '0';
    signal r_edge   : std_logic;
    signal f_edge   : std_logic;
    signal sim_done : boolean := false;
begin
    uut: entity work.edge_detector
        port map (
            clk    => clk,
            rst    => rst,
            echo_s => echo_s,
            r_edge => r_edge,
            f_edge => f_edge
        );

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

    stim_proc: process
    begin
        -- Asenkron reset
        rst    <= '1';
        echo_s <= '0';
        wait for 20 ns;
        rst    <= '0';
        wait until rising_edge(clk);
        wait for 1 ns;
        assert (r_edge = '0' and f_edge = '0') report "HATA: Bosta iken kenar sinyali 0 olmali!" severity error;

        -- Yukselen kenar (sync_2ff cikisi gibi saat kenarindan hemen sonra degisir)
        echo_s <= '1';
        wait for 1 ns;
        assert (r_edge = '1' and f_edge = '0') report "HATA: r_edge=1 bekleniyordu!" severity error;

        -- Sonraki saat kenarinda r_edge tekrar 0 olmali
        wait until rising_edge(clk);
        wait for 1 ns;
        assert (r_edge = '0' and f_edge = '0') report "HATA: r_edge sadece 1 cevrim 1 olmali!" severity error;

        -- Bir cevrim daha sabit 1 kal
        wait until rising_edge(clk);
        wait for 1 ns;
        assert (r_edge = '0' and f_edge = '0') report "HATA: Sabit 1 iken kenar sinyali olusmamali!" severity error;

        -- Dusen kenar
        echo_s <= '0';
        wait for 1 ns;
        assert (r_edge = '0' and f_edge = '1') report "HATA: f_edge=1 bekleniyordu!" severity error;

        -- Sonraki saat kenarinda f_edge tekrar 0 olmali
        wait until rising_edge(clk);
        wait for 1 ns;
        assert (r_edge = '0' and f_edge = '0') report "HATA: f_edge sadece 1 cevrim 1 olmali!" severity error;

        report "PASS: tb_edge_detector basariyla tamamlandi." severity note;
        sim_done <= true;
        wait;
    end process;
end Behavioral;
