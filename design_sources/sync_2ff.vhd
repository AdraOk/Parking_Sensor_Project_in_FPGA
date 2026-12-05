library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity sync_2ff is
    Port ( 
        clk       : in  std_logic; 
        rst       : in  std_logic;
        echo      : in  std_logic; 
        echo_sync : out std_logic
    );
end sync_2ff;

architecture Behavioral of sync_2ff is
    signal ff1 : std_logic := '0';
    signal ff2 : std_logic := '0';
begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                ff1 <= '0';
                ff2 <= '0';
            else
                ff1 <= echo;
                ff2 <= ff1;
            end if;
        end if;
    end process;

    echo_sync <= ff2;

end Behavioral;
