library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_led_buzzer_ctrl is
end tb_led_buzzer_ctrl;

architecture Behavioral of tb_led_buzzer_ctrl is
    signal dist_cm : STD_LOGIC_VECTOR(8 downto 0) := (others => '0');
    signal blk, blow, bhigh : STD_LOGIC := '0';
    signal lg, ly, lr, buz : STD_LOGIC;
begin
    blk   <= not blk after 40 ns;
    blow  <= not blow after 20 ns;
    bhigh <= not bhigh after 5 ns;

    dut : entity work.led_buzzer_ctrl
        port map (dist_cm, blk, blow, bhigh, lg, ly, lr, buz);

    process
    begin
        dist_cm <= std_logic_vector(to_unsigned(20, 9)); wait for 200 ns; 
        dist_cm <= std_logic_vector(to_unsigned(12, 9)); wait for 200 ns; 
        dist_cm <= std_logic_vector(to_unsigned(7, 9));  wait for 200 ns; 
        dist_cm <= std_logic_vector(to_unsigned(3, 9));  wait for 200 ns;
        wait;
    end process;
end Behavioral;
