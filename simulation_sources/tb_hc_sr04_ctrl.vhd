library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_hc_sr04_ctrl is
end tb_hc_sr04_ctrl;

architecture Behavioral of tb_hc_sr04_ctrl is
    constant CLK_PERIOD : time := 10 ns;

    signal clk          : STD_LOGIC := '0';
    signal rst          : STD_LOGIC := '0';
    signal tick_1us     : STD_LOGIC := '0';
    signal echo_rise    : STD_LOGIC := '0';
    signal echo_fall    : STD_LOGIC := '0';
    signal trig         : STD_LOGIC;
    signal load_reg     : STD_LOGIC;
    signal distance_raw : STD_LOGIC_VECTOR(8 downto 0);
    signal sim_done     : boolean := false;
begin
    uut: entity work.hc_sr04_ctrl
        generic map (
            SIM_MODE => true
        )
        port map (
            clk          => clk,
            rst          => rst,
            tick_1us     => tick_1us,
            echo_rise    => echo_rise,
            echo_fall    => echo_fall,
            trig         => trig,
            load_reg     => load_reg,
            distance_raw => distance_raw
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

    -- Hizli simulasyon icin her 5 saat cevriminde 1 tick_1us uret
    tick_proc: process
    begin
        while not sim_done loop
            tick_1us <= '0';
            for i in 1 to 4 loop
                wait until rising_edge(clk);
            end loop;
            tick_1us <= '1';
            wait until rising_edge(clk);
        end loop;
        wait;
    end process;

    stim_proc: process
        variable trig_ticks : integer := 0;
    begin
        -- Reset
        rst <= '1';
        wait for 30 ns;
        rst <= '0';

        -- SENARYO 1: Normal olcum (10 cm = 10 * 58 = 580 tick_1us)
        wait until trig = '1';
        trig_ticks := 0;
        while trig = '1' loop
            wait until rising_edge(clk);
            if tick_1us = '1' then
                trig_ticks := trig_ticks + 1;
            end if;
        end loop;
        assert trig_ticks >= 11
            report "HATA: TRIG darbesi en az 11 us olmali, olculen: " & integer'image(trig_ticks) severity error;

        -- WAIT_ECHO durumundayken echo_rise gonder (tick_1us=0 aninda hizala)
        wait until rising_edge(clk) and tick_1us = '0';
        echo_rise <= '1';
        wait until rising_edge(clk);
        echo_rise <= '0';

        -- MEASURE durumunda 580 adet tick_1us bekle (10 cm)
        for i in 1 to 580 loop
            wait until rising_edge(clk) and tick_1us = '1';
        end loop;

        -- echo_fall gonder -> LATCH durumuna gecis
        wait until rising_edge(clk) and tick_1us = '0';
        echo_fall <= '1';
        wait until rising_edge(clk);
        echo_fall <= '0';
        wait for 1 ns;

        assert load_reg = '1'
            report "HATA: LATCH durumunda load_reg=1 olmali!" severity error;
        assert unsigned(distance_raw) = 10
            report "HATA: Beklenen mesafe 10 cm, olculen: " & integer'image(to_integer(unsigned(distance_raw))) severity error;

        -- SENARYO 2: WAIT_ECHO Timeout testi (echo_rise gondermeden yeni trig beklenir)
        wait until trig = '1';
        wait until trig = '0';
        -- Timeout (2000 tick) + Cooldown (100 tick) sonrasi yeni trig gelmeli
        wait until trig = '1' for 200 us;
        assert trig = '1' report "HATA: WAIT_ECHO timeout sonrasi yeni TRIG olusmadi!" severity error;

        -- SENARYO 3: MEASURE Timeout testi (echo_rise var, echo_fall yok)
        wait until trig = '0';
        wait until rising_edge(clk) and tick_1us = '0';
        echo_rise <= '1';
        wait until rising_edge(clk);
        echo_rise <= '0';

        wait until trig = '1' for 200 us;
        assert trig = '1' report "HATA: MEASURE timeout sonrasi yeni TRIG olusmadi!" severity error;

        report "PASS: tb_hc_sr04_ctrl basariyla tamamlandi." severity note;
        sim_done <= true;
        wait;
    end process;
end Behavioral;
