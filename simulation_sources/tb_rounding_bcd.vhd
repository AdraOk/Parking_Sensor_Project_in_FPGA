library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity tb_rounding_bcd is
end tb_rounding_bcd;

architecture Behavioral of tb_rounding_bcd is
    signal distance_cm : STD_LOGIC_VECTOR(8 downto 0) := (others => '0');
    signal bcd_h       : STD_LOGIC_VECTOR(3 downto 0);
    signal bcd_t       : STD_LOGIC_VECTOR(3 downto 0);
    signal bcd_o       : STD_LOGIC_VECTOR(3 downto 0);
begin
    uut: entity work.rounding_bcd
        port map (
            distance_cm => distance_cm,
            bcd_h       => bcd_h,
            bcd_t       => bcd_t,
            bcd_o       => bcd_o
        );

    stim_proc: process
        type int_arr is array (natural range <>) of integer;
        constant TEST_VALS : int_arr := (0, 1, 5, 9, 10, 15, 42, 99, 100, 128, 255, 309, 499, 511);
        variable exp_h, exp_t, exp_o : integer;
    begin
        for i in TEST_VALS'range loop
            distance_cm <= std_logic_vector(to_unsigned(TEST_VALS(i), 9));
            wait for 10 ns;

            exp_h := TEST_VALS(i) / 100;
            exp_t := (TEST_VALS(i) / 10) mod 10;
            exp_o := TEST_VALS(i) mod 10;

            assert (to_integer(unsigned(bcd_h)) = exp_h and
                    to_integer(unsigned(bcd_t)) = exp_t and
                    to_integer(unsigned(bcd_o)) = exp_o)
                report "HATA: Girdi=" & integer'image(TEST_VALS(i)) &
                       " Beklenen=" & integer'image(exp_h) & integer'image(exp_t) & integer'image(exp_o) &
                       " Alinan="   & integer'image(to_integer(unsigned(bcd_h))) &
                                      integer'image(to_integer(unsigned(bcd_t))) &
                                      integer'image(to_integer(unsigned(bcd_o)))
                severity error;
        end loop;

        report "PASS: tb_rounding_bcd tum degerlerde basarili." severity note;
        wait;
    end process;
end Behavioral;
