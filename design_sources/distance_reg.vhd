library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity distance_reg is
    Port ( 
        clk      : in  std_logic;
        rst      : in  std_logic;
        load_reg : in  std_logic;
        d_in     : in  std_logic_vector(8 downto 0);
        d_out    : out std_logic_vector(8 downto 0)
    );
end distance_reg;

architecture Behavioral of distance_reg is
    signal reg_data : std_logic_vector(8 downto 0) := (others => '0');
begin

    process(clk)
    begin
        if rising_edge(clk) then
         if rst = '1' then
             reg_data <= (others => '0');
            
            elsif load_reg = '1' then
            reg_data <= d_in;
            end if;
       
                end if;
    end process;

    d_out <= reg_data;

end Behavioral;
