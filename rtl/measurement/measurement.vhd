--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : measurement.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Measures the phase of the local PPS against the GNSS PPS
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity measurement is
    port (
        clk        : in std_logic;
        rst        : in std_logic;
        local_pps  : in std_logic;
        gnss_pps   : in std_logic;
        gnss_rx    : in std_logic;
        gnss_tx    : out std_logic;
        tdc_sclk   : out std_logic;
        tdc_cs_n   : out std_logic;
        tdc_mosi   : out std_logic;
        tdc_miso   : in std_logic;
        tdc_int    : in std_logic;
        tdc_refclk : out std_logic;
        phase_meas : out signed(31 downto 0);
        meas_valid : out std_logic;
        gnss_fix   : out std_logic
    );
end entity measurement;

architecture rtl of measurement is

begin
    tdc_cs_n   <= '1';
    gnss_tx    <= '1';
    tdc_sclk   <= '0';
    tdc_mosi   <= '0';
    tdc_refclk <= '0';
    meas_valid <= '0';
    gnss_fix   <= '0';
    phase_meas <= (others => '0');
end architecture rtl;