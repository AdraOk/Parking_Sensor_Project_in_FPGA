library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity edge_detector is
  Port(
    clk, rst, echo_s: in std_logic; -- echo_s: echo_sync from sync_2ff
    r_edge, f_edge: out std_logic -- r_edge: a rising-edge pulse of 1 clock cycle / f_edge: a falling-edge pulse of 1 clock cycle
    );
  end edge_detector;

architecture behavioral of edge_detector is
  signal d:std_logic:='0';
begin
  process(clk,rst)
  begin
    if (rst='1') then
      d<='0';
    elsif rising_edge(clk) then
      d<=echo_s;
    end if;
  end process;

  r_edge<= echo_s and not d;
  f_edge<=(not echo_s) and d;
end behavioral;
