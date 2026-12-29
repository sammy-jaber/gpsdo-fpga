--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci_regs_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the SCI registers. Checks address decoding, read data
--   and writes to pps_width_us.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity sci_regs_tb is
    generic (runner_cfg : string);
end entity sci_regs_tb;

architecture sim of sci_regs_tb is
    signal clk           : std_logic                     := '0';
    signal rst           : std_logic                     := '1';
    signal dac_value     : unsigned(19 downto 0)         := (others => '0');
    signal locked        : std_logic                     := '0';
    signal reg_addr      : std_logic_vector(7 downto 0)  := (others => '0');
    signal reg_wdata     : std_logic_vector(31 downto 0) := (others => '0');
    signal reg_wr        : std_logic                     := '0';
    signal addr_ok       : std_logic;
    signal addr_writable : std_logic;
    signal reg_rdata     : std_logic_vector(31 downto 0);
    signal pps_width_us  : unsigned(18 downto 0);

begin
    -- Instantiate the SCI registers under test
    u_sci_regs : entity work.sci_regs
        port map(
            clk           => clk,
            rst           => rst,
            dac_value     => dac_value,
            locked        => locked,
            reg_addr      => reg_addr,
            reg_wdata     => reg_wdata,
            reg_wr        => reg_wr,
            addr_ok       => addr_ok,
            addr_writable => addr_writable,
            reg_rdata     => reg_rdata,
            pps_width_us  => pps_width_us
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Set the address and check the outputs
    p_check : process
    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("read_id") then
                wait for 100 ns;
                rst      <= '0';
                reg_addr <= x"00";
                wait for 100 ns;
                check_equal(addr_ok, '1', "ID address not found");
                check_equal(addr_writable, '0', "ID is not read-only");
                check_equal(reg_rdata, std_logic_vector'(x"47505344"), "Wrong ID");

            elsif run("write_pps_width") then
                wait for 100 ns;
                rst       <= '0';
                reg_addr  <= x"01";
                reg_wdata <= std_logic_vector(to_unsigned(5000, 32));
                reg_wr    <= '1';
                wait for 100 ns;
                reg_wr <= '0';
                wait for 100 ns;
                check_equal(pps_width_us, 5000, "Pulse width not changed");

            elsif run("write_read_only") then
                wait for 100 ns;
                rst       <= '0';
                reg_addr  <= x"00";
                reg_wdata <= std_logic_vector(to_unsigned(1234, 32)); -- Anything but ID
                reg_wr    <= '1';
                wait for 100 ns;
                reg_wr <= '0';
                wait for 100 ns;
                check_equal(reg_rdata, std_logic_vector'(x"47505344"), "ID was overwritten");
                check_equal(pps_width_us, 100000, "Default pulse width changed");

            elsif run("bad_address") then
                wait for 100 ns;
                rst       <= '0';
                reg_addr  <= x"FF";
                wait for 100 ns;
                check_equal(addr_ok, '0', "Bad addresss accepted");
                check_equal(addr_writable, '0', "Bad address writable");
                check_equal(reg_rdata, std_logic_vector'(x"00000000"), "Bad address returned data");
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;

end architecture sim;