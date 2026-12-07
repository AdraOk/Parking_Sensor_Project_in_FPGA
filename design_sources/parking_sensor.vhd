library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity parking_sensor is
  Generic(SIM_MODE: boolean:=false);
  Port(
    clk, rst, echo: in std_logic;
    trig, led_g, led_y,Led_r, buzzer, lcd_rs, lcd_en: out std_logic;
    seg: out std_logic_vector(6 downto 0);
    an: out std_logic_vector(3 downto 0);
    lcd_data: out std_logic_vector(7 downto 0)
    );
end parking_sensor;

architecture structural of parking_sensor is
  signal tick_1us, tick_1khz, blink_clk, buz_low_clk, buz_high_clk, load_reg: std_logic;
  signal echo_sync, echo_rise, echo_fall : std_logic;
  signal distance_raw, distance_cm : std_logic_vector(8 downto 0);
  signal bcd_h, bcd_t, bcd_o: std_logic_vector(3 downto 0);
begin
  u_clk_div: entity work.clock_divider
    generic map(SIM_MODE=> SIM_MODE)
    port map(
      clk=>clk,
      rst=>rst,
      tick_1us=>tick_1us,
      tick_1khz=>tick_1khz,
      blink_clk=>blink_clk,
      buz_low_clk=>buz_low_clk,
      buz_high_clk=>buz_high_clk
    );
  u_sync: entity work.sync_2ff
    port map(
      clk=>clk,
      rst=>rst,
      echo=>echo,
      echo_sync=>echo_sync
    );
  u_edge: entity work.edge_detector
    port map(
      clk=>clk,
      rst=>rst,
      echo_s=>echo_sync,
      r_edge=>echo_rise,
      f_edge=>echo_fall
    );
  u_sensor: entity work.hc_sr04_ctrl
    generic map (SIM_MODE => SIM_MODE)
    port map(
      clk =>clk,
      rst=>rst,
       tick_1us=>tick_1us,
      echo_rise=>echo_rise,
      echo_fall=>echo_fall,
      trig=>trig,
      load_reg=>load_reg,
      distance_raw=>distance_raw
    );
  u_reg: entity work.distance_reg
    port map(
      clk=>clk,
      rst=>rst,
      load_reg=>load_reg,
      d_in=>distance_raw,
      d_out=>distance_cm
    );
  u_alert: entity work.led_buzzer_ctrl
    port map(
      distance_cm=>distance_cm,
      blink_clk=>blink_clk,
      buz_low_clk=>buz_low_clk,
      buz_high_clk=>buz_high_clk,
      led_g=>led_g,
      led_y=>led_y,
      led_r=>led_r,
      buzzer=>buzzer
    );
  u_bcd: entity work.rounding_bcd
    port map(
      distance_cm=>distance_cm,
      bcd_h=>bcd_h,
      bcd_t=>bcd_t,
      bcd_o=>bcd_o
    );
  u_7seg:entity work.seven_seg_ctrl
    port map(
      clk=>clk,
      rst=>rst,
      tick_1khz=>tick_1khz,
      bcd_h=>bcd_h,
      bcd_t=>bcd_t,
      bcd_o=>bcd_o,
      seg=>seg,
      an=>an
    );
  u_lcd: entity work.lcd_ctrl
    port map(
      clk=>clk,
      rst=>rst,
      tick_1khz=>tick_1khz,
      hundreds=>bcd_h,
      tens=>bcd_t,
      ones=>bcd_o,
      lcd_rs=>lcd_rs,
      lcd_en=>lcd_en,
      lcd_data=>lcd_data
    );
end structural;
