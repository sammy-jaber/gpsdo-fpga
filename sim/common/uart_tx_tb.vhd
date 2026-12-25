--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : uart_tx_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the generic UART transmitter.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity uart_tx_tb is
    generic (runner_cfg : string);
end entity uart_tx_tb;

architecture sim of uart_tx_tb is
    signal clk      : std_logic                    := '0';
    signal rst      : std_logic                    := '1';
    signal tx_start : std_logic                    := '0';
    signal tx_byte  : std_logic_vector(7 downto 0) := (others => '0');
    signal tx       : std_logic;
    signal tx_busy  : std_logic;

    constant bit_period : time                         := 8600 ns;
    constant test_byte  : std_logic_vector(7 downto 0) := x"A5";

begin
    -- Instantiate the UART transmitter
    u_uart_tx : entity work.uart_tx
        port map(
            clk      => clk,
            rst      => rst,
            tx_start => tx_start,
            tx_byte  => tx_byte,
            tx       => tx,
            tx_busy  => tx_busy
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Send a byte and check each bit on the line
    p_check : process
    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("transmit_byte") then
                wait for 100 ns;
                rst <= '0';

                tx_byte  <= test_byte; -- Hand over the byte
                tx_start <= '1';       -- Pulse start for one clock
                wait for 100 ns;
                tx_start <= '0';
                check_equal(tx_busy, '1', "Not busy after start");
            
                wait until tx = '0' for bit_period; -- Wait for the start bit
                check_equal(tx, '0', "No start bit");

                wait for bit_period / 2; -- Move to the middle of the start bit
                check_equal(tx, '0', "Start bit too short");

                for i in 0 to 7 loop -- Check each data bit, least significant first
                    wait for bit_period;
                    check_equal(tx, test_byte(i), "Wrong data bit");
                end loop;

                wait for bit_period; -- Middle of the stop bit
                check_equal(tx, '1', "No stop bit");

                wait until tx_busy = '0' for bit_period;
                check_equal(tx_busy, '0', "Still busy after stop bit");
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;

end architecture sim;