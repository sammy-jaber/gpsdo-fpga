--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : pps_timing.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Generates a local PPS signal from 10 MHz clock with phase alignment.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pps_timing is
    generic (
        count_max : natural := 9_999_999 -- 10 MHz clock, so 10 million cycles for 1 second
    );
    port (
        clk        : in std_logic;
        rst        : in std_logic;
        phase_jump : in std_logic;
        local_pps  : out std_logic
    );
end entity pps_timing;

architecture rtl of pps_timing is

    signal pps_counter : unsigned(23 downto 0) := (others => '0'); -- Counts 10 MHz clock cycles
    signal pps_reg     : std_logic             := '0';             -- Register pps output 1 clock wide 

begin
    p_pps_counter : process (clk, rst)
    begin
        if rst = '1' then
            pps_counter <= (others => '0');
            pps_reg     <= '0';
        elsif rising_edge(clk) then
            if phase_jump = '1' then -- Realign pps phase on request
                pps_counter <= (others => '0');
                pps_reg     <= '0'; -- No pps pulse on the same clock as phase jump
            elsif pps_counter = count_max then
                pps_counter <= (others => '0');
                pps_reg     <= '1';
            else
                pps_counter <= pps_counter + 1;
                pps_reg     <= '0';
            end if;
        end if;
    end process p_pps_counter;

    local_pps <= pps_reg;

end architecture rtl;