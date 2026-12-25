--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : uart_rx_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the generic UART receiver.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity uart_rx_tb is
    generic (runner_cfg : string);
end entity uart_rx_tb;

architecture sim of uart_rx_tb is
    signal clk      : std_logic := '0';
    signal rst      : std_logic := '1';
    signal rx       : std_logic := '1';
    signal rx_valid : std_logic;
    signal rx_byte  : std_logic_vector(7 downto 0);

    constant bit_period : time                         := 8600 ns;
    constant test_byte  : std_logic_vector(7 downto 0) := x"A5";

begin
    -- Instantiate the UART receiver
    u_uart_rx : entity work.uart_rx
        port map (
            clk      => clk,
            rst      => rst,
            rx       => rx,
            rx_valid => rx_valid,
            rx_byte  => rx_byte
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Send a byte to the receiver and check it comes out
    p_check : process
    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("receive_byte") then
                wait for 100 ns;
                rst <= '0';
                rx  <= '0'; -- Start bit
                wait for bit_period;

                for i in 0 to 7 loop -- Data bits, least significant first
                    rx <= test_byte(i);
                    wait for bit_period;
                end loop;
                rx <= '1'; -- Stop bit
                wait until rx_valid = '1' for bit_period;
                check_equal(rx_valid, '1', "No valid pulse");
                check_equal(rx_byte, test_byte, "Wrong byte received");

            elsif run("bad_stop_bit") then
                wait for 100 ns;
                rst <= '0';
                rx  <= '0'; -- Start bit
                wait for bit_period;

                for i in 0 to 7 loop -- Data bits, least significant first
                    rx <= test_byte(i);
                    wait for bit_period;
                end loop;
                rx <= '0'; -- Bad stop bit
                wait until rx_valid = '1' for bit_period;
                check_equal(rx_valid, '0', "Pulse on bad stop bit");
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;

end architecture sim;