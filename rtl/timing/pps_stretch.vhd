--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : pps_stretch.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Stretches the one-clock PPS to a set width in microseconds.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pps_stretch is
    port (
        clk          : in std_logic;
        rst          : in std_logic;
        pps_in       : in std_logic;
        pps_width_us : in unsigned(18 downto 0);
        pps_out      : out std_logic
    );
end entity pps_stretch;

architecture rtl of pps_stretch is

    signal prescaler     : unsigned(3 downto 0)  := (others => '0'); -- One microsecond tick counter
    signal width_count   : unsigned(18 downto 0) := (others => '0'); -- Microseconds elapsed in pulse
    signal pps_stretched : std_logic             := '0';             -- Registered stretched PPS output

begin
    