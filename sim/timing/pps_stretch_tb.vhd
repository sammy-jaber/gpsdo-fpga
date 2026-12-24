--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : pps_stretch_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the PPS pulse stretcher.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity pps_stretch_tb is
    generic (runner_cfg : string);
end entity pps_stretch_tb;

architecture sim of pps_stretch_tb is

    signal clk          : std_logic             := '0';
    signal rst          : std_logic             := '1';
    signal pps_in       : std_logic             := '0';
    signal pps_width_us : unsigned(18 downto 0) := to_unsigned(3, 19); -- 3 µs, short to keep the sim fast
    signal pps_out      : std_logic;

begin
    -- Instantiate the PPS pulse stretcher
    u_pps_stretch : entity work.pps_stretch
        port map (
            clk          => clk,
            rst          => rst,
            pps_in       => pps_in,
            pps_width_us => pps_width_us,
            pps_out      => pps_out
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Check the output of the PPS pulse stretcher
    p_check : process
    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("pulse_width") then
                wait for 100 ns;
                rst    <= '0';
                pps_in <= '1';
                wait for 100 ns;
                pps_in <= '0';
                check_equal(pps_out, '1', "Pulse not started");
                wait for 2800 ns;
                check_equal(pps_out, '1', "Pulse ended too early");
                wait for 300 ns;
                check_equal(pps_out, '0', "Pulse ended too late");
            elsif run("zero_width") then
                pps_width_us <= to_unsigned(0, 19);
                wait for 100 ns;
                rst    <= '0';
                pps_in <= '1';
                wait for 100 ns;
                pps_in <= '0';
                check_equal(pps_out, '0', "Output not off at zero width");
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;

end architecture sim;