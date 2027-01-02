--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : spi_master_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the generic SPI master. Loops mosi back to miso and
--   checks that each byte sent comes back.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity spi_master_tb is
    generic (
        runner_cfg : string;
        spi_mode   : natural := 0;
        lsb_first  : boolean := false
    );
end entity spi_master_tb;

architecture sim of spi_master_tb is
    signal clk      : std_logic                    := '0';
    signal rst      : std_logic                    := '1';
    signal tx_byte  : std_logic_vector(7 downto 0) := (others => '0');
    signal tx_dv    : std_logic                    := '0';
    signal tx_last  : std_logic                    := '0';
    signal tx_ready : std_logic;
    signal rx_byte  : std_logic_vector(7 downto 0);
    signal rx_dv    : std_logic;
    signal sclk     : std_logic;
    signal mosi     : std_logic;
    signal miso     : std_logic;
    signal cs_n     : std_logic;

begin
    -- Instantiate the SPI master
    u_spi_master : entity work.spi_master
        generic map(
            spi_mode         => spi_mode,
            lsb_first        => lsb_first,
            cs_inactive_clks => 20
        )
        port map(
            clk      => clk,
            rst      => rst,
            tx_byte  => tx_byte,
            tx_dv    => tx_dv,
            tx_last  => tx_last,
            tx_ready => tx_ready,
            rx_byte  => rx_byte,
            rx_dv    => rx_dv,
            sclk     => sclk,
            mosi     => mosi,
            miso     => miso,
            cs_n     => cs_n
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Loop mosi back to miso
    miso <= mosi;

    -- Send a byte and check each bit on the line
    p_check : process
        --- Hand one byte to the SPI master
        -- Hand one byte to the SPI master
        procedure send_byte(data : std_logic_vector(7 downto 0); last : std_logic) is
        begin
            tx_byte <= data;
            tx_last <= last;
            tx_dv   <= '1';
            wait until rising_edge(clk);
            tx_dv <= '0';
        end procedure send_byte;

    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("loopback_byte") then
                wait for 100 ns;
                rst <= '0';
                send_byte(x"A5", '1'); -- 1010 0101, so a dropped or swapped bit shows up
                wait until rx_dv = '1' for 20 us;
                check_equal(rx_dv, '1', "No byte received");
                check_equal(rx_byte, std_logic_vector'(x"A5"), "Wrong byte received");

            elsif run("multi_byte") then
                wait for 100 ns;
                rst <= '0';

                send_byte(x"DE", '0');
                wait until rx_dv = '1' for 20 us;
                check_equal(rx_dv, '1', "No byte received");
                check_equal(rx_byte, std_logic_vector'(x"DE"), "Wrong byte received");
                check_equal(cs_n, '0', "Chip select released early");

                send_byte(x"AD", '0');
                wait until rx_dv = '1' for 20 us;
                check_equal(rx_dv, '1', "No byte received");
                check_equal(rx_byte, std_logic_vector'(x"AD"), "Wrong byte received");
                check_equal(cs_n, '0', "Chip select released early");

                send_byte(x"BE", '0');
                wait until rx_dv = '1' for 20 us;
                check_equal(rx_dv, '1', "No byte received");
                check_equal(rx_byte, std_logic_vector'(x"BE"), "Wrong byte received");
                check_equal(cs_n, '0', "Chip select released early");

                send_byte(x"EF", '1'); -- Last byte
                wait until rx_dv = '1' for 20 us;
                check_equal(rx_dv, '1', "No byte received");
                check_equal(rx_byte, std_logic_vector'(x"EF"), "Wrong byte received");
                wait for 100 ns;
                check_equal(cs_n, '1', "Chip select not released");

            elsif run("cs_gap") then
                wait for 100 ns;
                rst <= '0';

                send_byte(x"A5", '1');
                wait until rx_dv = '1' for 20 us;
                check_equal(rx_dv, '1', "No byte received");

                -- Partway through the gap
                wait for 1 us;
                check_equal(cs_n, '1', "Chip select not released");
                check_equal(tx_ready, '0', "Ready before the gap ended");

                -- After the gap
                wait for 2 us;
                check_equal(tx_ready, '1', "Not ready after the gap");
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;

end architecture sim;