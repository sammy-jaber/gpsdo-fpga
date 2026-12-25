--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : rst_sync_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the reset synchronizer.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity rst_sync_tb is
    generic (runner_cfg : string);
end entity rst_sync_tb;

architecture sim of rst_sync_tb is

    signal clk     : std_logic := '0';
    signal rst_in  : std_logic := '1';
    signal rst_out : std_logic;

begin
    -- Instantiate the reset synchronizer
    u_rst_sync : entity work.rst_sync
        port map(
            clk     => clk,
            rst_in  => rst_in,
            rst_out => rst_out
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Reset generation
    rst_in <= '1', '0' after 200 ns, '1' after 400 ns;

    -- Check the output of the reset synchronizer
    p_check : process

    begin
        test_runner_setup(runner, runner_cfg);
        wait for 300 ns;
        check_equal(rst_out, '1', "Reset released too early");
        wait for 60 ns;
        check_equal(rst_out, '0', "Reset not released");
        wait for 41 ns;
        check_equal(rst_out, '1', "Reset not asserted immediately");
        test_runner_cleanup(runner);
    end process p_check;
    
end architecture sim;