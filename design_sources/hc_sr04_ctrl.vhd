library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity hc_sr04_ctrl is
    Generic ( 
    SIM_MODE : boolean := false -- Set to true for faster simulation
    );
        Port (
            clk          : in  STD_LOGIC;
            rst          : in  STD_LOGIC;
            tick_1us     : in  STD_LOGIC;
            echo_rise    : in  STD_LOGIC;
            echo_fall    : in  STD_LOGIC;
            trig         : out STD_LOGIC;
            load_reg     : out STD_LOGIC;
            distance_raw : out STD_LOGIC_VECTOR(8 downto 0)
        );
    end hc_sr04_ctrl;

architecture Behavioral of hc_sr04_ctrl is
    function sel_val(sim_v, real_v : integer) return integer is
    begin
        if SIM_MODE then return sim_v; else return real_v; end if;
    end function;

    constant TRIG_US     : integer := 11;                     -- 10..11 us guaranteed pulse
    constant TIMEOUT_US  : integer := sel_val(2000, 25000);    -- ~431 cm max (< 511 overflow)
    constant COOLDOWN_US : integer := sel_val(100, 60000);    -- 60 ms between measurements

    type state_type is (IDLE, TRIG_ST, WAIT_ECHO, MEASURE, LATCH, COOLDOWN);
    signal state, next_state : state_type;

    signal us_cnt   : unsigned(15 downto 0) := (others => '0');
    signal cm_cnt   : unsigned(8 downto 0)  := (others => '0');
    signal div58    : unsigned(5 downto 0)  := (others => '0'); 
begin
    
    process(clk, rst)
    begin
        if rst = '1' then
            state  <= IDLE;
            us_cnt <= (others => '0');
            cm_cnt <= (others => '0');
            div58  <= (others => '0');
        elsif rising_edge(clk) then
            state <= next_state;

            if state /= next_state then
                us_cnt <= (others => '0');
                if next_state = MEASURE then
                    cm_cnt <= (others => '0');
                    div58  <= (others => '0');
                end if;
            elsif tick_1us = '1' then
                us_cnt <= us_cnt + 1;
                if state = MEASURE then
                    if div58 = 57 then 
                        div58  <= (others => '0');
                        cm_cnt <= cm_cnt + 1;
                    else
                        div58 <= div58 + 1;
                    end if;
                end if;
            end if;
        end if;
    end process;

    process(state, us_cnt, echo_rise, echo_fall)
    begin
        next_state <= state;
        trig       <= '0';
        load_reg   <= '0';

        case state is
            when IDLE =>
                next_state <= TRIG_ST;

            when TRIG_ST =>
                trig <= '1';
                if us_cnt >= TRIG_US then
                    next_state <= WAIT_ECHO;
                end if;

            when WAIT_ECHO =>
                if echo_rise = '1' then
                    next_state <= MEASURE;
                elsif us_cnt >= TIMEOUT_US then 
                    next_state <= COOLDOWN;
                end if;

            when MEASURE =>
                if echo_fall = '1' then
                    next_state <= LATCH;
                elsif us_cnt >= TIMEOUT_US then 
                    next_state <= COOLDOWN;
                end if;

            when LATCH =>
                load_reg   <= '1';
                next_state <= COOLDOWN;

            when COOLDOWN =>
                if us_cnt >= COOLDOWN_US then 
                    next_state <= IDLE;
                end if;
        end case;
    end process;

    distance_raw <= std_logic_vector(cm_cnt);
end Behavioral;
