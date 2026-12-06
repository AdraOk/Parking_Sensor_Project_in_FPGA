library IEEE;
use IEEE.STD_LOGIC_1164;

entity sim is
end sim;
  
architecture behavioral of sim is
    signal clk, rst, echo: std_logic:='0';
    signal trig, led_g, led_y,Led_r, buzzer: std_logic;
    signal lcd_rs, lcd_en: std_logic;
    signal seg: std_logic_vector(6 downto 0);
    signal an: std_logic_vector(3 downto 0);
    signal lcd_data: std_logic_vector(7 downto 0)
begin
  clk<=not clk after 5 ns;
  dut: entity work.perking_sensor
    generic map(SIM_MODE=> SIM_MODE)
    port map(
      clk=>clk,
      rst=>rst,
      echo=>echo,
      trig=>trig,
      led_g=>led_g,
      led_y=>led_y,
      led_r=>led_r,
      buzzer=>buzzer,
      seg=>seg, 
      an=>an,
      lcd_rs=>lcd_rs,
      lcd_en=>lcd_en,
      lcd_data=>lcd_data
    );

  process
  begin
    rst<='
      

      
end behavioral;
