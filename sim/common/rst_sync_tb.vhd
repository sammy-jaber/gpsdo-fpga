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

entity rst_sync_tb is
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
        wait for 300 ns;
        assert rst_out = '1' report "Reset released too early" severity failure;
        wait for 60 ns;
        assert rst_out = '0' report "Reset not released" severity failure;
        wait for 41 ns;
        assert rst_out = '1' report "Reset not asserted immediately" severity failure;
        report "Testbench passed" severity note;
        wait;
    end process p_check;
end architecture sim;