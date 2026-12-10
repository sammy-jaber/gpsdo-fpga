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

entity pps_timing_tb is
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
    clk <= not clk after 10 ns;

    -- Reset generation
    rst <= '1', '0' after 100 ns;

    -- Phase jump generation
    phase_jump <= '0', '1' after 500 ns, '0' after 600 ns;
    
    -- Check the output of the PPS timing generator
    p_check : process
    begin
        wait for 1000 ns;
        assert local_pps = '1' report "PPS not generated" severity failure;
        wait for 100 ns;
        assert local_pps = '0' report "PPS pulse too long" severity failure;
        report "Testbench passed" severity note;
        wait;
    end process p_check;
end architecture sim;