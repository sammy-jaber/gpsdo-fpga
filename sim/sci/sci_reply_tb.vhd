--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci_reply_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the SCI reply sender. Checks the K or E reply on its
--   own, and the full six-byte reply to a good read.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity sci_reply_tb is
    generic (runner_cfg : string);
end entity sci_reply_tb;

architecture sim of sci_reply_tb is
    signal clk       : std_logic                     := '0';
    signal rst       : std_logic                     := '1';
    signal reg_rdata : std_logic_vector(31 downto 0) := (others => '0');
    signal reg_addr  : std_logic_vector(7 downto 0)  := (others => '0');
    signal cmd_done  : std_logic                     := '0';
    signal cmd_write : std_logic                     := '0';
    signal cmd_ok    : std_logic                     := '0';
    signal tx_byte   : std_logic_vector(7 downto 0);
    signal tx_start  : std_logic;
    signal tx_busy   : std_logic;
    signal tx        : std_logic;
    signal mon_valid : std_logic;
    signal mon_byte  : std_logic_vector(7 downto 0);

    constant bit_period : time := 8600 ns;

begin
    -- Instantiate the SCI reply under test
    u_sci_reply : entity work.sci_reply
        port map(
            clk       => clk,
            rst       => rst,
            reg_rdata => reg_rdata,
            reg_addr  => reg_addr,
            cmd_done  => cmd_done,
            cmd_write => cmd_write,
            cmd_ok    => cmd_ok,
            tx_byte   => tx_byte,
            tx_start  => tx_start,
            tx_busy   => tx_busy
        );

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

    -- Listens to tx and catches each reply byte
    u_monitor : entity work.uart_rx
        port map(
            clk      => clk,
            rst      => rst,
            rx       => tx,
            rx_valid => mon_valid,
            rx_byte  => mon_byte
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Act as the parser and registers, and check the reply
    p_check : process

        procedure receive_byte (data : std_logic_vector(7 downto 0)) is
        begin
            wait until mon_valid = '1' for 20 * bit_period;
            check_equal(mon_valid, '1', "No reply byte");
            check_equal(mon_byte, data, "Wrong reply byte");
        end procedure receive_byte;

    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("good_read") then
                wait for 100 ns;
                rst       <= '0';
                reg_rdata <= x"12345678";
                reg_addr  <= x"05";
                cmd_ok    <= '1';
                cmd_done  <= '1';
                wait for 100 ns;
                cmd_done <= '0';
                receive_byte (x"4b");
                receive_byte (x"05");
                receive_byte (x"12");
                receive_byte (x"34");
                receive_byte (x"56");
                receive_byte (x"78");

            elsif run("good_wirte") then
                wait for 100 ns;
                rst       <= '0';
                cmd_ok    <= '1';
                cmd_done  <= '1';
                cmd_write <= '1';
                wait for 100 ns;
                cmd_done <= '0';
                receive_byte (x"4b"); -- K

            elsif run("error") then
                wait for 100 ns;
                rst       <= '0';
                cmd_ok    <= '0';
                cmd_done  <= '1';
                wait for 100 ns;
                cmd_done <= '0';
                receive_byte (x"45"); -- E
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;

end architecture sim;