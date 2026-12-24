--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Serial Command Interface for reading status and writing settings
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sci is
    port (
        clk          : in std_logic;
        rst          : in std_logic;
        sci_rx       : in std_logic;
        sci_tx       : out std_logic;
        settings     : out std_logic_vector(31 downto 0);
        dac_value    : in unsigned(19 downto 0);
        locked       : in std_logic;
        pps_width_us : out unsigned(18 downto 0)
    );
end entity sci;

architecture rtl of sci is

begin
    sci_tx       <= '1';
    settings     <= (others => '0');
    pps_width_us <= to_unsigned(100000, 19); -- Default 100 ms, until sci is written
end architecture rtl;