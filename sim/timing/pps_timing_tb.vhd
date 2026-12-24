--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : pps_timing_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the PPS timing generator.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity pps_timing_tb is
    generic (runner_cfg : string);
end entity pps_timing_tb;

architecture sim of pps_timing_tb is

    signal clk        : std_logic := '0';
    signal rst        : std_logic := '1';
    signal phase_jump : std_logic := '0';
    signal local_pps  : std_logic;

begin
    -- Instantiate the PPS timing generator
    u_pps_timing : entity work.pps_timing
        generic map(
            count_max => 9 -- For simulation, pulse every 10 clock cycles (1 MHz)
        )
        port map(
            clk        => clk,
            rst        => rst,
            phase_jump => phase_jump,
            local_pps  => local_pps
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Check the output of the PPS timing generator
    p_check : process
    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("phase_jump_realigns") then
                wait for 100 ns;
                rst <= '0';
                wait for 400 ns;
                phase_jump <= '1';
                wait for 100 ns;
                phase_jump <= '0';
                wait for 510 ns;
                check_equal(local_pps, '0', "Phase jump not detected");
                wait for 500 ns;
                check_equal(local_pps, '1', "Pulse not detected");
                wait for 100 ns;
                check_equal(local_pps, '0', "Pulse too long");
                wait for 900 ns;
                check_equal(local_pps, '1', "Second pulse not detected");
            elsif run("normal_pulse") then
                wait for 100 ns;
                rst <= '0';
                wait for 1000 ns;
                check_equal(local_pps, '1', "First pulse not detected");
                wait for 500 ns;
                check_equal(local_pps, '0', "Pulse not cleared");
                wait for 500 ns;
                check_equal(local_pps, '1', "Second pulse not detected");
            elsif run("reset_mid_count") then
                wait for 100 ns;
                rst <= '0';
                wait for 500 ns;
                rst <= '1';
                wait for 100 ns;
                rst <= '0';
                wait for 400 ns;
                check_equal(local_pps, '0', "Reset did not restart count");
                wait for 600 ns;
                check_equal(local_pps, '1', "Pulse not detected after reset");
            elsif run("jump_on_pulse") then
                wait for 100 ns;
                rst <= '0';
                wait for 900 ns;
                phase_jump <= '1';
                wait for 100 ns;
                phase_jump <= '0';
                check_equal(local_pps, '0', "Pulse not suppressed after phase jump");
                wait for 1000 ns;
                check_equal(local_pps, '1', "Pulse not detected after phase jump");
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;
    
end architecture sim;