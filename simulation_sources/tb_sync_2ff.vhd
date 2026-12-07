library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_sync_2ff is
end tb_sync_2ff;

architecture Behavioral of tb_sync_2ff is

    component sync_2ff
        Port ( 
            clk       : in  std_logic; 
            rst       : in  std_logic;
            echo      : in  std_logic; 
            echo_sync : out std_logic
        );
    end component;

    signal clk       : std_logic := '0';
    signal rst       : std_logic := '0';
    signal echo      : std_logic := '0';
    signal echo_sync : std_logic;

    constant clk_period : time := 10 ns;

begin

    uut: sync_2ff port map (
        clk       => clk,
        rst       => rst,
        echo      => echo,
        echo_sync => echo_sync
    );

    clk_process : process
    begin
        clk <= '0';
        wait for clk_period / 2;
        clk <= '1';
        wait for clk_period / 2;
    end process;

    stim_proc: process
    begin		
        -- 1. Başlangıçta reset aktif
        rst  <= '1';
        echo <= '0';
        wait for 25 ns;
        
        -- 2. Reset bırakılır
        rst <= '0';
        wait for 20 ns;
        
        -- 3. Echo sinyali gelir (1 olur)
        echo <= '1';
        wait for 50 ns;
        
        -- 4. Echo sinyali kesilir (0 olur)
        echo <= '0';
        wait for 40 ns;
        
        -- 5. Çalışma anında tekrar reset testi
        echo <= '1';
        wait for 25 ns;
        rst <= '1';
        wait for 20 ns;
        rst <= '0';
        
        wait;
    end process;

end Behavioral;
