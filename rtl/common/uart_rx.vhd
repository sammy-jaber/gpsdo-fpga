--------------------------------------------------------------------------------
-- Project     : GPSDO FPGA
-- File        : uart_rx.vhd
-- Author      : Sammy Jaber
--
-- Description:
--   Generic UART receiver. Receives eight data bits, no parity and one stop
--   bit, at a set clock frequency and baud rate.
--
--   Set clk_freq_hz to the input clock in hertz, and baud_rate to the line
--   rate in bits per second. The clock should be at least 16 times the baud
--   rate.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity uart_rx is
    generic (
        clk_freq_hz : natural := 10_000_000;
        baud_rate   : natural := 115_200
    );
    port (
        clk      : in std_logic;
        rst      : in std_logic;
        rx       : in std_logic;
        rx_valid : out std_logic;
        rx_byte  : out std_logic_vector(7 downto 0)
    );
end entity uart_rx;

architecture rtl of uart_rx is
    constant clks_per_bit      : natural := clk_freq_hz / baud_rate;
    constant clks_per_half_bit : natural := clks_per_bit / 2;

    type state_type is (
        idle,  -- Waiting for the line to go low
        start, -- Checking the middle of the start bit
        data,  -- Sampling the eight data bits
        stop   -- Checking the stop bit
    );

    signal state : state_type := idle;

    signal rx_sync                 : std_logic_vector(1 downto 0) := "11";
    attribute async_reg            : string;
    attribute async_reg of rx_sync : signal is "TRUE";

    signal clk_count  : integer range 0 to clks_per_bit - 1 := 0;
    signal bit_index  : integer range 0 to 7                := 0;
    signal rx_data    : std_logic_vector(7 downto 0)        := (others => '0');
    signal data_valid : std_logic                           := '0';

begin

    rx_valid <= data_valid;
    rx_byte  <= rx_data;

    p_uart_rx : process (clk, rst)
    begin
        if rst = '1' then
            rx_sync    <= "11";
            clk_count  <= 0;
            bit_index  <= 0;
            data_valid <= '0';
            state      <= idle;
        elsif rising_edge(clk) then
            rx_sync(0) <= rx;
            rx_sync(1) <= rx_sync(0);
            data_valid <= '0';

            case state is

                    -- Idle state
                when idle =>
                    clk_count <= 0;
                    bit_index <= 0;

                    if rx_sync(1) = '0' then -- Start bit detected
                        state <= start;
                    end if;

                    -- Start state
                when start =>
                    if clk_count = clks_per_half_bit then
                        if rx_sync(1) = '0' then -- Still low, so real start bit
                            clk_count <= 0;          -- Restart the count so samples land mid-bit
                            state     <= data;
                        else -- Line went high, so it was a glitch
                            state <= idle;
                        end if;
                    else
                        clk_count <= clk_count + 1;
                    end if;

                    -- Data state
                when data =>
                    if clk_count < clks_per_bit - 1 then -- Count to middle of next bit
                        clk_count <= clk_count + 1;
                    else
                        clk_count          <= 0;
                        rx_data(bit_index) <= rx_sync(1);

                        if bit_index < 7 then
                            bit_index <= bit_index + 1;
                        else
                            bit_index <= 0;
                            state     <= stop;
                        end if;
                    end if;

                    -- Stop state
                when stop =>
                    if clk_count < clks_per_bit - 1 then -- Count to middle of the stop bit
                        clk_count <= clk_count + 1;
                    else
                        if rx_sync(1) = '1' then
                            data_valid <= '1';
                        end if;
                        clk_count <= 0;
                        state     <= idle;
                    end if;
            end case;
        end if;
    end process p_uart_rx;

end architecture rtl;