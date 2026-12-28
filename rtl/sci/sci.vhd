--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Top level for the Serial Command Interface. Wires the UART receiver and
--   transmitter to the parser, registers and reply sender.
--   See docs/sci_protocol.md for the frame format and register map.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sci is
    port (
        clk          : in std_logic;
        rst          : in std_logic;
        sci_rx       : in std_logic;
        sci_tx       : out std_logic;
        settings     : out std_logic_vector(31 downto 0);
        dac_value    : in unsigned(19 downto 0);
        locked       : in std_logic;
        pps_width_us : out unsigned(18 downto 0)
    );
end entity sci;

architecture structural of sci is

    signal rx_valid      : std_logic;
    signal rx_byte       : std_logic_vector(7 downto 0);
    signal tx_start      : std_logic;
    signal tx_byte       : std_logic_vector(7 downto 0);
    signal tx_busy       : std_logic;
    signal reg_addr      : std_logic_vector(7 downto 0);
    signal reg_wdata     : std_logic_vector(31 downto 0);
    signal reg_wr        : std_logic;
    signal addr_ok       : std_logic;
    signal addr_writable : std_logic;
    signal cmd_done      : std_logic;
    signal cmd_write     : std_logic;
    signal cmd_ok        : std_logic;
    signal reg_rdata     : std_logic_vector(31 downto 0);

begin

    settings <= (others => '0'); -- Not used yet

    -- UART receiver
    u_uart_rx : entity work.uart_rx
        port map(
            clk      => clk,
            rst      => rst,
            rx       => sci_rx,
            rx_valid => rx_valid,
            rx_byte  => rx_byte
        );

    -- UART transmitter
    u_uart_tx : entity work.uart_tx
        port map(
            clk      => clk,
            rst      => rst,
            tx_start => tx_start,
            tx_byte  => tx_byte,
            tx       => sci_tx,
            tx_busy  => tx_busy
        );

    -- SCI parser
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

    -- SCI registers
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

    -- SCI reply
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

end architecture structural;