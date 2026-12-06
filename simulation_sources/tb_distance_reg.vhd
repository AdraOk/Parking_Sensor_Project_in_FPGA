library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_distance_reg is
end tb_distance_reg;

architecture Behavioral of tb_distance_reg is
    signal clk, rst, load_en : STD_LOGIC := '0';
    signal d_in, d_out : STD_LOGIC_VECTOR(8 downto 0) := (others => '0');
begin
    clk <= not clk after 5 ns; -- 100 MHz

    dut : entity work.distance_reg
        port map (
            clk     => clk,
            rst     => rst,
            load_en => load_en,
            d_in    => d_in,
            d_out   => d_out
        );

    process
    begin
        -- Reset testi
        rst <= '1'; wait for 20 ns;
        rst <= '0'; wait for 20 ns;

        -- load_en = 0 iken veri degisir ama d_out degismemeli
        d_in <= std_logic_vector(to_unsigned(12, 9));
        wait for 30 ns;

        -- load_en = 1 ile 12 cm kaydedilir
        load_en <= '1'; wait for 10 ns;
        load_en <= '0'; wait for 30 ns;

        -- Yeni veri (7 cm) gelir, load_en = 0 iken eski deger (12) korunur
        d_in <= std_logic_vector(to_unsigned(7, 9));
        wait for 30 ns;

        -- load_en = 1 ile 7 cm kaydedilir
        load_en <= '1'; wait for 10 ns;
        load_en <= '0'; wait for 30 ns;

        -- Tekrar reset testi (d_out 0 olmali)
        rst <= '1'; wait for 20 ns;
        rst <= '0'; wait for 30 ns;
        wait;
    end process;
end Behavioral;
