--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : control.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Disciplines the OCXO to GNSS by steering the DAC by phase measurement
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity control is
    port (
        clk         : in std_logic;
        rst         : in std_logic;
        phase_meas  : in signed(31 downto 0);
        meas_valid  : in std_logic;
        gnss_fix    : in std_logic;
        settings    : in std_logic_vector(31 downto 0);
        phase_jump  : out std_logic;
        dac_value   : out unsigned(19 downto 0);
        locked      : out std_logic;
        dac_rst_n   : out std_logic;
        dac_sdi     : out std_logic;
        dac_sdo     : in std_logic;
        dac_sclk    : out std_logic;
        dac_sync_n  : out std_logic;
        dac_load_n  : out std_logic;
        dac_clear_n : out std_logic;
        dac_alarm_n : in std_logic
    );
end entity control;

architecture rtl of control is

begin
    phase_jump  <= '0';
    dac_value   <= (others => '0');
    locked      <= '0';
    dac_rst_n   <= '0'; -- Hold DAC in reset
    dac_sdi     <= '0';
    dac_sclk    <= '0';
    dac_sync_n  <= '1';
    dac_load_n  <= '1';
    dac_clear_n <= '1';
end architecture rtl;