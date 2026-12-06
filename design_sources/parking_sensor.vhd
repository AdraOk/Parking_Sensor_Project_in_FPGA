library IEEE;
use IEEE.STD_LOGIC_1164;

entity sensor is
  Generic(SIM_MODE: boolean:=false);
  Port(
    clk, rst, echo: in std_logic;
    trig, led_g, led_y,Led_r, buz, lcd_rs, Lcd_data: out std_logic;
    seg: out std_logic_vector(6 downto 0);
    an: out std_logic_vector(3 downto 0);
    lcd_data: out std_logic_vector(7 downto 0)
    );
end sensor;

architecture structural of sensor is
  signal tick_us, tich_hz, clk_blink, clk_buz_low, clk_high_clk, load_reg: std_logic;
  signal echo_s, echo_r, echo_f : std_logic;
  signal dist_raw, dist_cm : std_logic_vector(8 downto 0);
  signal bcd_h, bcd_t, bcd_o: std_logic_vector(3 downto 0);
begin
  u_clk_div: entity work.clock_divider
    generic map(SIM_MODE=> SIM_MODE)
    port map(
      --en sonda yazılacak
    );
  u_sync: entity work.sync_2ff
    port map(
      --en sonda yazılacak
    );
  u_edge: entity work.edge_detector
    port map(
      --en sonda yazılacak
    );
  u_sensor: entity work.hc_sr04_ctrl
    port map(
      --en sonda yazılacak
    );
  u_reg: entity work.distance_reg
    port map(
      --en sonda yazılacak
    );
  u_alert: entity work.led_buzzer_ctrl
    port map(
      --en sonda yazılacak
    );
  u_bcd: entity work.rounding_bcd
    port map(
      --en sonda yazılacak
    );
  u_7seg:entity work.seven_seg_ctrl
    port map(
      --en sonda yazılacak
    );
  u_lcd: entity work.lcd_ctrl
    port map(
      --en sonda yazılacak
    );
end structural;
