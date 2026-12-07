library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity tb_seven_seg_ctrl is
end tb_seven_seg_ctrl;

architecture Behavioral of tb_seven_seg_ctrl is
    constant CLK_PERIOD : time := 10 ns;

    signal clk       : STD_LOGIC := '0';
    signal rst       : STD_LOGIC := '0';
    signal tick_1khz : STD_LOGIC := '0';
    signal bcd_h     : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal bcd_t     : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal bcd_o     : STD_LOGIC_VECTOR(3 downto 0) := (others => '0');
    signal seg       : STD_LOGIC_VECTOR(6 downto 0);
    signal an        : STD_LOGIC_VECTOR(3 downto 0);
    signal sim_done  : boolean := false;

    -- Bir sonraki haneye gecmek icin tek cevrimlik tick_1khz uretir
    procedure pulse_tick(signal clk_s : in STD_LOGIC; signal tick_s : out STD_LOGIC) is
    begin
        wait until rising_edge(clk_s);
        tick_s <= '1';
        wait until rising_edge(clk_s);
        tick_s <= '0';
        wait for 1 ns;
    end procedure;
begin
    uut: entity work.seven_seg_ctrl
        port map (
            clk       => clk,
            rst       => rst,
            tick_1khz => tick_1khz,
            bcd_h     => bcd_h,
            bcd_t     => bcd_t,
            bcd_o     => bcd_o,
            seg       => seg,
            an        => an
        );

    clk_proc: process
    begin
        while not sim_done loop
            clk <= '0';
            wait for CLK_PERIOD / 2;
            clk <= '1';
            wait for CLK_PERIOD / 2;
        end loop;
        wait;
    end process;

    stim_proc: process
    begin
        -- TEST 1: "005" -> AN0='5', AN1=Blank, AN2=Blank, AN3=Blank
        bcd_h <= "0000"; bcd_t <= "0000"; bcd_o <= "0101";
        rst <= '1';
        wait for 20 ns;
        rst <= '0';
        wait for 1 ns;

        assert (an = "1110" and seg = "0010010") report "HATA: 005 icin AN0='5' olmali!" severity error;
        pulse_tick(clk, tick_1khz);
        assert (an = "1101" and seg = "1111111") report "HATA: 005 icin AN1 bos (blank) olmali!" severity error;
        pulse_tick(clk, tick_1khz);
        assert (an = "1011" and seg = "1111111") report "HATA: 005 icin AN2 bos (blank) olmali!" severity error;
        pulse_tick(clk, tick_1khz);
        assert (an = "0111" and seg = "1111111") report "HATA: 005 icin AN3 bos (blank) olmali!" severity error;

        -- TEST 2: "042" -> AN0='2', AN1='4', AN2=Blank, AN3=Blank
        bcd_h <= "0000"; bcd_t <= "0100"; bcd_o <= "0010";
        pulse_tick(clk, tick_1khz); -- AN0
        assert (an = "1110" and seg = "0100100") report "HATA: 042 icin AN0='2' olmali!" severity error;
        pulse_tick(clk, tick_1khz); -- AN1
        assert (an = "1101" and seg = "0011001") report "HATA: 042 icin AN1='4' olmali!" severity error;
        pulse_tick(clk, tick_1khz); -- AN2
        assert (an = "1011" and seg = "1111111") report "HATA: 042 icin AN2 bos olmali!" severity error;
        pulse_tick(clk, tick_1khz); -- AN3
        assert (an = "0111" and seg = "1111111") report "HATA: 042 icin AN3 bos olmali!" severity error;

        -- TEST 3: "308" -> AN0='8', AN1='0' (gizlenmemeli), AN2='3', AN3=Blank
        bcd_h <= "0011"; bcd_t <= "0000"; bcd_o <= "1000";
        pulse_tick(clk, tick_1khz); -- AN0
        assert (an = "1110" and seg = "0000000") report "HATA: 308 icin AN0='8' olmali!" severity error;
        pulse_tick(clk, tick_1khz); -- AN1
        assert (an = "1101" and seg = "1000000") report "HATA: 308 icin AN1='0' olmali!" severity error;
        pulse_tick(clk, tick_1khz); -- AN2
        assert (an = "1011" and seg = "0110000") report "HATA: 308 icin AN2='3' olmali!" severity error;
        pulse_tick(clk, tick_1khz); -- AN3
        assert (an = "0111" and seg = "1111111") report "HATA: 308 icin AN3 bos olmali!" severity error;

        report "PASS: tb_seven_seg_ctrl basariyla tamamlandi." severity note;
        sim_done <= true;
        wait;
    end process;
end Behavioral;
