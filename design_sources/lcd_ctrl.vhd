library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity lcd_ctrl is
    Generic (
        -- Distance thresholds in cm (match led_buzzer_ctrl.vhd)
        DANGER_MAX_CM  : integer := 5;  -- 0 to 5 cm: DANGER
        CAUTION_MAX_CM : integer := 10; -- 6 to 10 cm: CAUTION
        SAFE_MAX_CM    : integer := 15  -- 11 to 15 cm: SAFE (> 15 cm: ERROR)
    );
    Port (
        clk      : in  STD_LOGIC;                    -- 100 MHz system clock
        rst      : in  STD_LOGIC;                    -- Active-high asynchronous reset
        tick_1khz: in  STD_LOGIC;                    -- 1 kHz (1 ms) enable pulse
        hundreds : in  STD_LOGIC_VECTOR(3 downto 0); -- BCD hundreds digit (cm -> m integer)
        tens     : in  STD_LOGIC_VECTOR(3 downto 0); -- BCD tens digit (cm -> 0.1 m)
        ones     : in  STD_LOGIC_VECTOR(3 downto 0); -- BCD ones digit (cm -> 0.01 m)
        lcd_rs   : out STD_LOGIC;                    -- Register Select (0: Cmd, 1: Data)
        lcd_en   : out STD_LOGIC;                    -- Enable strobe
        lcd_data : out STD_LOGIC_VECTOR(7 downto 0)  -- 8-bit ASCII/Command bus
    );
end lcd_ctrl;
