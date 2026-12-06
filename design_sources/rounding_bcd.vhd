library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

-- Converts 9-bit binary distance (0..511 cm) to 3 BCD digits (no hardware division)
entity rounding_bcd is
    port (
        distance_cm : in  STD_LOGIC_VECTOR(8 downto 0); -- Binary distance in cm
        bcd_h       : out STD_LOGIC_VECTOR(3 downto 0); -- Hundreds digit (0..5)
        bcd_t       : out STD_LOGIC_VECTOR(3 downto 0); -- Tens digit (0..9)
        bcd_o       : out STD_LOGIC_VECTOR(3 downto 0)  -- Ones digit (0..9)
    );
end entity rounding_bcd;

architecture RTL of rounding_bcd is
begin
    process(distance_cm)
        variable bin : unsigned(8 downto 0);
        variable bcd : unsigned(11 downto 0);
    begin
        bcd := (others => '0');
        bin := unsigned(distance_cm);

        -- Double Dabble (Shift-Add-3) algorithm
        for i in 0 to 8 loop
            if bcd(3 downto 0) >= 5 then
                bcd(3 downto 0) := bcd(3 downto 0) + 3;
            end if;
            if bcd(7 downto 4) >= 5 then
                bcd(7 downto 4) := bcd(7 downto 4) + 3;
            end if;
            if bcd(11 downto 8) >= 5 then
                bcd(11 downto 8) := bcd(11 downto 8) + 3;
            end if;
            bcd := bcd(10 downto 0) & bin(8);
            bin := bin(7 downto 0) & '0';
        end loop;

        bcd_h <= std_logic_vector(bcd(11 downto 8));
        bcd_t <= std_logic_vector(bcd(7 downto 4));
        bcd_o <= std_logic_vector(bcd(3 downto 0));
    end process;
end architecture RTL;
