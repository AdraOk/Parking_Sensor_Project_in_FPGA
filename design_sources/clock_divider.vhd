library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity clock_divider is
    Generic (
        SIM_MODE : boolean := false -- Set to true for faster simulation
    );
    Port (
        clk          : in  STD_LOGIC; -- 100 MHz system clock
        rst          : in  STD_LOGIC; -- Asynchronous active-high reset
        tick_1us     : out STD_LOGIC; -- 1 MHz (1 us single-cycle enable pulse)
        tick_1khz    : out STD_LOGIC; -- 1 kHz (7-segment refresh pulse)
        blink_clk    : out STD_LOGIC; -- 2 Hz (LED blink square wave)
        buz_low_clk  : out STD_LOGIC; -- 500 Hz (Caution buzzer square wave)
        buz_high_clk : out STD_LOGIC  -- 2 kHz (Danger buzzer square wave)
    );
end clock_divider;

architecture Dataflow of clock_divider is
    -- Helper function to select simulation or hardware terminal counts
    function sel_val(sim_v, real_v : integer) return integer is -- if we cannot access to the XILINX ARTIX 7 FPGA BOARD for that moment, we can simulate in vivado virtually with low values to fast simulations.
    begin
        if SIM_MODE then return sim_v; else return real_v; end if;
    end function;

    constant MAX_1US   : integer := sel_val(4, 99);           -- 100 cycles (1 us)
    constant MAX_1KHZ  : integer := sel_val(9, 99_999);       -- 100,000 cycles (1 ms)
    constant MAX_BLINK : integer := sel_val(19, 24_999_999);  -- 250 ms toggle (2 Hz)
    constant MAX_LOW   : integer := sel_val(11, 99_999);      -- 1 ms toggle (500 Hz)
    constant MAX_HIGH  : integer := sel_val(5, 24_999);       -- 250 us toggle (2 kHz)

    -- Current state signals (Register outputs)
    signal c_1us, c_1khz, c_blink, c_low, c_high : integer := 0; -- counter registers: There are five channel that count and hold which clock pulse sent lastly
    signal s_tick_1us, s_tick_1khz s_blink, s_low, s_high : STD_LOGIC := '0'; -- output registers made by D flip-flops: It contains values that will be sent to output ports. It makes readable for invert function.

    -- Dataflow internal wires (Combinational logic outputs)
    signal hit_1us, hit_1khz, hit_blink, hit_low, hit_high : STD_LOGIC; -- comparator outputs: when related counter hits max value it turns to 1 otherwise it is 0.
    signal next_c_1us, next_c_1khz, next_c_blink           : integer; -- next value of counters: physically connected to D input of D flip-flop and it contains next value for next clock signal
    signal next_c_low, next_c_high                         : integer; 
    signal next_blink, next_low, next_high                 : STD_LOGIC; -- next value of square waves: when hit values turns to 1, it inverts present state, when it is 0, present state is kept waiting at the start of D input of D flip-flop.

begin
    -- =========================================================================
    -- 1. COMPARATORS: Check if counters reached their terminal counts
    -- =========================================================================
    hit_1us   <= '1' when c_1us   = MAX_1US   else '0'; 
    hit_1khz  <= '1' when c_1khz  = MAX_1KHZ  else '0'; 
    hit_blink <= '1' when c_blink = MAX_BLINK else '0';
    hit_low   <= '1' when c_low   = MAX_LOW   else '0';
    hit_high  <= '1' when c_high  = MAX_HIGH  else '0';

    -- =========================================================================
    -- 2. ADDERS & MUXES (Next-State Logic): Reset on hit, otherwise increment
    -- =========================================================================
    next_c_1us   <= 0 when hit_1us   = '1' else c_1us   + 1;
    next_c_1khz  <= 0 when hit_1khz  = '1' else c_1khz  + 1;
    next_c_blink <= 0 when hit_blink = '1' else c_blink + 1;
    next_c_low   <= 0 when hit_low   = '1' else c_low   + 1;
    next_c_high  <= 0 when hit_high  = '1' else c_high  + 1;

    -- =========================================================================
    -- 3. TOGGLE LOGIC (NOT + MUX): Invert on hit, otherwise hold state
    -- =========================================================================
    next_blink <= not s_blink when hit_blink = '1' else s_blink;
    next_low   <= not s_low   when hit_low   = '1' else s_low;
    next_high  <= not s_high  when hit_high  = '1' else s_high;

    -- =========================================================================
    -- 4. REGISTER BANK (Pure D Flip-Flops - no combinational logic inside)
    -- =========================================================================
    reg_bank: process(clk, rst)
    begin
        if rst = '1' then
            c_1us       <= 0;   c_1khz      <= 0;
            c_blink     <= 0;   c_low       <= 0;   c_high <= 0;
            s_tick_1us  <= '0'; s_tick_1khz <= '0';
            s_blink     <= '0'; s_low       <= '0'; s_high <= '0';
        elsif rising_edge(clk) then
            c_1us       <= next_c_1us;
            c_1khz      <= next_c_1khz;
            c_blink     <= next_c_blink;
            c_low       <= next_c_low;
            c_high      <= next_c_high;
            s_tick_1us  <= hit_1us;
            s_tick_1khz <= hit_1khz;
            s_blink     <= next_blink;
            s_low       <= next_low;
            s_high      <= next_high;
        end if;
    end process;

    -- =========================================================================
    -- 5. OUTPUT ASSIGNMENTS
    -- =========================================================================
    tick_1us     <= s_tick_1us;
    tick_1khz    <= s_tick_1khz;
    blink_clk    <= s_blink;
    buz_low_clk  <= s_low;
    buz_high_clk <= s_high;

end Dataflow;
