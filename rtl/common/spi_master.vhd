--------------------------------------------------------------------------------
-- Project     : GPSDO FPGA
-- File        : spi_master.vhd
-- Author      : Sammy Jaber
--
-- Description:
--   Generic SPI master. Sends a byte one bit at a time on MOSI.
--
--   Set clk_freq_hz to the input clock in hertz, and baud_rate to the line
--   rate in bits per second. The clock should be at least 16 times the baud
--   rate.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity spi_master is
    generic (
        clk_freq_hz      : natural              := 10_000_000;
        sclk_freq_hz     : natural              := 1_000_000;
        spi_mode         : natural range 0 to 3 := 0;
        cs_inactive_clks : natural              := 1
    );

    );

end entity spi_master;