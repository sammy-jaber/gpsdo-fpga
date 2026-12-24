--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : gpsdo_top.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Top level of the GPSDO design.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity gpsdo_top is
    port (
        -- Clock
        clk_10mhz : in std_logic;

        -- GNSS Receiver
        gnss_pps : in std_logic; -- asynchronous input
        gnss_rx  : in std_logic;
        gnss_tx  : out std_logic;

        -- TDC
        tdc_sclk   : out std_logic;
        tdc_cs_n   : out std_logic;
        tdc_mosi   : out std_logic;
        tdc_miso   : in std_logic;
        tdc_int    : in std_logic;
        tdc_refclk : out std_logic;
        tdc_pps    : out std_logic;

        -- DAC
        dac_rst_n   : out std_logic;
        dac_sdi     : out std_logic;
        dac_sdo     : in std_logic;
        dac_sclk    : out std_logic;
        dac_sync_n  : out std_logic;
        dac_load_n  : out std_logic;
        dac_clear_n : out std_logic;
        dac_alarm_n : in std_logic;

        -- Serial Command Interface
        sci_rx : in std_logic;
        sci_tx : out std_logic;

        -- Outputs
        lock_led : out std_logic;
        pps_out  : out std_logic
    );
end entity gpsdo_top;

architecture structural of gpsdo_top is

    signal rst       : std_logic;
    signal local_pps : std_logic;

    -- Measurement to control
    signal phase_meas : signed(31 downto 0); -- ps
    signal meas_valid : std_logic;           -- one-clock pulse per new value
    signal gnss_fix   : std_logic;           -- GNSS receiver has a fix

    -- Control outputs
    signal phase_jump : std_logic;             -- one-clock realign command
    signal dac_value  : unsigned(19 downto 0); -- DAC value to set (20 bits)
    signal locked     : std_logic;             -- GPSDO is locked

    -- SCI outputs
    signal settings     : std_logic_vector(31 downto 0); -- to become a record
    signal pps_width_us : unsigned(18 downto 0);         -- PPS output width in microseconds

begin

    -- Reset synchronizer
    u_rst_sync : entity work.rst_sync
        port map(
            clk     => clk_10mhz,
            rst_in  => '0', -- tied low until PLL lock detection is implemented
            rst_out => rst
        );

    -- PPS Timing
    u_pps_timing : entity work.pps_timing
        port map(
            clk        => clk_10mhz,
            rst        => rst,
            phase_jump => phase_jump,
            local_pps  => local_pps
        );

    -- Measurement
    u_measurement : entity work.measurement
        port map(
            clk        => clk_10mhz,
            rst        => rst,
            local_pps  => local_pps,
            gnss_pps   => gnss_pps,
            gnss_rx    => gnss_rx,
            gnss_tx    => gnss_tx,
            tdc_sclk   => tdc_sclk,
            tdc_cs_n   => tdc_cs_n,
            tdc_mosi   => tdc_mosi,
            tdc_miso   => tdc_miso,
            tdc_int    => tdc_int,
            tdc_refclk => tdc_refclk,
            phase_meas => phase_meas,
            meas_valid => meas_valid,
            gnss_fix   => gnss_fix
        );

    -- Control
    u_control : entity work.control
        port map(
            clk         => clk_10mhz,
            rst         => rst,
            phase_meas  => phase_meas,
            meas_valid  => meas_valid,
            gnss_fix    => gnss_fix,
            settings    => settings,
            phase_jump  => phase_jump,
            dac_value   => dac_value,
            locked      => locked,
            dac_rst_n   => dac_rst_n,
            dac_sdi     => dac_sdi,
            dac_sdo     => dac_sdo,
            dac_sclk    => dac_sclk,
            dac_sync_n  => dac_sync_n,
            dac_load_n  => dac_load_n,
            dac_clear_n => dac_clear_n,
            dac_alarm_n => dac_alarm_n
        );

    -- Serial Command Interface
    u_sci : entity work.sci
        port map(
            clk          => clk_10mhz,
            rst          => rst,
            sci_rx       => sci_rx,
            sci_tx       => sci_tx,
            settings     => settings,
            dac_value    => dac_value,
            locked       => locked,
            pps_width_us => pps_width_us
        );

    -- PPS Pulse Stretcher
    u_pps_pulse_stretch : entity work.pps_pulse_stretch
        port map(
            clk          => clk_10mhz,
            rst          => rst,
            pps_in       => local_pps,
            pps_width_us => pps_width_us,
            pps_out      => pps_out
        );

    -- Direct connections to pins
    lock_led <= locked;
    tdc_pps  <= local_pps;

end architecture structural;