library IEEE;
use IEEE.STD_LOGIC_1164;

entity sensor is
  Generic(SIM_MODE: boolean:=false);
  Port(
    clk, rst, echo: in std_logic;
    trig, led_g, led_y,Led_r, buzzer, lcd_rs, Lcd_en: out std_logic;
    seg: out std_logic_vector(6 downto 0);
    an: out std_logic_vector(3 downto 0);
    lcd_data: out std_logic_vector(7 downto 0)
    );
end sensor;

architecture structural of sensor is
  signal tick_us, tich_hz, clk_blink, clk_buz_low, clk_buz_h, load_reg: std_logic;
  signal echo_s, echo_r, echo_f : std_logic;
  signal dist_raw, dist_cm : std_logic_vector(8 downto 0);
  signal bcd_h, bcd_t, bcd_o: std_logic_vector(3 downto 0);
begin
  u_clk_div: entity work.clock_divider
    generic map(SIM_MODE=> SIM_MODE)
    port map(
      =>clk,
      =>rst,
      =>tick_us,
      =>tick_hz,
      =>clk_blink,
      =>clk_buz_low,
      =>clk_buz_h
    );
  u_sync: entity work.sync_2ff
    port map(
      =>clk,
      =>rst,
      =>echo,
      =>echo_s
    );
  u_edge: entity work.edge_detector
    port map(
      clk=>clk,
      rst=>rst,
      echo_s=>echo_s,
      r_edge=>echo_r,
      f_edge=>echo_f
    );
  u_sensor: entity work.hc_sr04_ctrl
    port map(
      =>clk,
      =>rst,
      =>tick_us,
      =>echo_r,
      =>echo_f,
      =>trig,
      =>load_reg,
      =>dist_raw
    );
  u_reg: entity work.distance_reg
    port map(
      =>clk,
      =>rst,
      =>load_reg,
      =>dist_raw,
      =>dist_cm
    );
  u_alert: entity work.led_buzzer_ctrl
    port map(
      =>dist_cm,
      =>clk_blink,
      =>clk_buz_low,
      =>clk_buz_h,
      =>led_g,
      =>led_r,
      =>led_y,
      =>buzzer
    );
  u_bcd: entity work.rounding_bcd
    port map(
      =>dist_cm,
      =>bcd_h,
      =>bcd_t,
      =>bcd_o
    );
  u_7seg:entity work.seven_seg_ctrl
    port map(
      =>clk,
      =>rst,
      =>tick_hz,
      =>bcd_h,
      =>bcd_t,
      =>bcd_o,
      =>seg,
      =>an
    );
  u_lcd: entity work.lcd_ctrl
    port map(
      =>clk,
      =>rst,
      =>tick_hz,
      =>bcd_h,
      =>bcd_t,
      =>bcd_o,
      =>lcd_rs,
      =>lcd_en,
      =>lcd_data
    );
end structural;
