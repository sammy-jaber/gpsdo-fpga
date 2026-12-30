--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci_parser_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the SCI parser. Checks reads, writes, bad commands
--   and the timeout.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity sci_parser_tb is
    generic (runner_cfg : string);
end entity sci_parser_tb;

architecture sim of sci_parser_tb is
    signal clk           : std_logic                    := '0';
    signal rst           : std_logic                    := '1';
    signal rx_byte       : std_logic_vector(7 downto 0) := (others => '0');
    signal rx_valid      : std_logic                    := '0';
    signal reg_addr      : std_logic_vector(7 downto 0);
    signal reg_wdata     : std_logic_vector(31 downto 0);
    signal reg_wr        : std_logic;
    signal addr_ok       : std_logic := '0';
    signal addr_writable : std_logic := '0';
    signal cmd_done      : std_logic;
    signal cmd_write     : std_logic;
    signal cmd_ok        : std_logic;

begin
    -- Instantiate the SCI parser under test
    u_sci_parser : entity work.sci_parser
        port map(
            clk           => clk,
            rst           => rst,
            rx_byte       => rx_byte,
            rx_valid      => rx_valid,
            reg_addr      => reg_addr,
            reg_wdata     => reg_wdata,
            reg_wr        => reg_wr,
            addr_ok       => addr_ok,
            addr_writable => addr_writable,
            cmd_done      => cmd_done,
            cmd_write     => cmd_write,
            cmd_ok        => cmd_ok
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Send command bytes and check the outputs
    p_check : process
        procedure send_byte (data : std_logic_vector(7 downto 0)) is
        begin
            rx_byte  <= data;
            rx_valid <= '1';
            wait until rising_edge(clk);
            rx_valid <= '0';
        end procedure send_byte;

    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("read_id") then
                wait for 100 ns;
                rst           <= '0';
                addr_ok       <= '1';
                addr_writable <= '0';
                send_byte(x"52"); -- R
                send_byte(x"00"); -- ID address
                wait until cmd_done = '1' for 1 us;
                check_equal(cmd_done, '1', "Command never finished");
                check_equal(cmd_ok, '1', "Read rejected");
                check_equal(cmd_write, '0', "Read seen as a write");
                check_equal(reg_addr, std_logic_vector'(x"00"), "Wrong address");

            elsif run("write_pps_width") then
                wait for 100 ns;
                rst           <= '0';
                addr_ok       <= '1';
                addr_writable <= '1';
                send_byte(x"57"); -- W
                send_byte(x"01"); -- PPS width address
                send_byte(x"12"); -- Data MSB first
                send_byte(x"34");
                send_byte(x"56");
                send_byte(x"78");
                wait until cmd_done = '1' for 1 us;
                check_equal(cmd_done, '1', "Command never finished");
                check_equal(cmd_ok, '1', "Write rejected");
                check_equal(cmd_write, '1', "Write seen as a read");
                check_equal(reg_addr, std_logic_vector'(x"01"), "Wrong address");
                check_equal(reg_wdata, std_logic_vector'(x"12345678"), "Wrong write data");
                check_equal(reg_wr, '1', "No write strobe");

            elsif run("write_read_only") then
                wait for 100 ns;
                rst           <= '0';
                addr_ok       <= '1';
                addr_writable <= '0';
                send_byte(x"57"); -- W
                send_byte(x"00"); -- Read-only address
                send_byte(x"12"); -- Data MSB first
                send_byte(x"34");
                send_byte(x"56");
                send_byte(x"78");
                wait until cmd_done = '1' for 1 us;
                check_equal(cmd_done, '1', "Command never finished");
                check_equal(cmd_ok, '0', "Write to read-only accepted");
                check_equal(cmd_write, '1', "Write seen as a read");
                check_equal(reg_wr, '0', "Read-only register written");

            elsif run("bad_command") then
                wait for 100 ns;
                rst           <= '0';
                addr_ok       <= '1';
                addr_writable <= '0';
                send_byte(x"ff"); -- Not R or W command
                wait until cmd_done = '1' for 1 us;
                check_equal(cmd_done, '1', "Command never finished");
                check_equal(cmd_ok, '0', "Invalid command accepted");

            elsif run("timeout") then
                wait for 100 ns;
                rst           <= '0';
                addr_ok       <= '1';
                addr_writable <= '0';
                send_byte(x"52"); -- R
                wait until cmd_done = '1' for 12 ms;
                check_equal(cmd_done, '1', "No timeout");
                check_equal(cmd_ok, '0', "Timed-out command accepted");
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;

end architecture sim;