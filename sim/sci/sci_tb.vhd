--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci_tb.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Testbench for the Serial Command Interface. Sends peek and poke
--   commands down sci_rx and checks the replies on sci_tx.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

library vunit_lib;
context vunit_lib.vunit_context;

entity sci_tb is
    generic (runner_cfg : string);
end entity sci_tb;

architecture sim of sci_tb is
    signal clk          : std_logic := '0';
    signal rst          : std_logic := '1';
    signal sci_rx       : std_logic := '1';
    signal sci_tx       : std_logic;
    signal settings     : std_logic_vector(31 downto 0);
    signal dac_value    : unsigned(19 downto 0) := (others => '0');
    signal locked       : std_logic             := '0';
    signal pps_width_us : unsigned(18 downto 0);
    signal mon_valid    : std_logic;
    signal mon_byte     : std_logic_vector(7 downto 0);

    constant bit_period : time := 8600 ns;

begin
    -- Instantiate the SCI under test
    u_sci : entity work.sci
        port map(
            clk          => clk,
            rst          => rst,
            sci_rx       => sci_rx,
            sci_tx       => sci_tx,
            settings     => settings,
            dac_value    => dac_value,
            locked       => locked,
            pps_width_us => pps_width_us
        );

    -- Listens to sci_tx and catches each reply byte
    u_monitor : entity work.uart_rx
        port map(
            clk      => clk,
            rst      => rst,
            rx       => sci_tx,
            rx_valid => mon_valid,
            rx_byte  => mon_byte
        );

    -- Clock generation
    clk <= not clk after 50 ns;

    -- Send commands and check the replies
    p_check : process
        -- Send one byte down sci_rx, like a PC would
        procedure send_byte (data : std_logic_vector(7 downto 0)) is
        begin
            sci_rx <= '0'; -- Start bit
            wait for bit_period;

            for i in 0 to 7 loop -- Data bits, least significant first
                sci_rx <= data(i);
                wait for bit_period;
            end loop;

            sci_rx <= '1'; -- Stop bit
            wait for bit_period;
        end procedure send_byte;

        procedure receive_byte (data : std_logic_vector(7 downto 0)) is
        begin
            wait until mon_valid = '1' for 20 * bit_period;
            check_equal(mon_valid, '1', "No reply byte");
            check_equal(mon_byte, data, "Wrong reply byte");
        end procedure receive_byte;

    begin
        test_runner_setup(runner, runner_cfg);
        while test_suite loop
            if run("read_id") then
                wait for 100 ns;
                rst <= '0';
                send_byte(x"52");    -- R
                send_byte(x"00");    -- ID address
                receive_byte(x"4B"); -- K
                receive_byte(x"00"); -- Address echo
                receive_byte(x"47"); -- "GPSD"
                receive_byte(x"50");
                receive_byte(x"53");
                receive_byte(x"44");

            elsif run("read_back") then
                wait for 100 ns;
                rst <= '0';
                send_byte(x"57"); -- W
                send_byte(x"01"); -- PPS width address
                send_byte(x"00"); -- Data, MSB first
                send_byte(x"00");
                send_byte(x"03");
                send_byte(x"E8");
                send_byte(x"52");    -- R
                send_byte(x"01");    -- PPS width address
                receive_byte(x"4B"); -- K
                receive_byte(x"01"); -- Address echo
                receive_byte(x"00"); -- Data, MSB first
                receive_byte(x"00");
                receive_byte(x"03");
                receive_byte(x"E8");
                check_equal(pps_width_us, 1000, "PPS width not updated");

            elsif run("error") then
                wait for 100 ns;
                rst <= '0';
                send_byte(x"FF");    -- Bad command byte
                receive_byte(x"45"); -- E
            end if;
        end loop;
        test_runner_cleanup(runner);
    end process p_check;

end architecture sim;