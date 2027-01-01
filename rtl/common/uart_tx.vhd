--------------------------------------------------------------------------------
-- Project     : GPSDO FPGA
-- File        : uart_tx.vhd
-- Author      : Sammy Jaber
--
-- Description:
--   Generic UART transmitter. Sends eight data bits, no parity and one stop
--   bit, at a set clock frequency and baud rate.
--
--   Set clk_freq_hz to the input clock in hertz, and baud_rate to the line
--   rate in bits per second. The clock should be at least 16 times the baud
--   rate.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity uart_tx is
    generic (
        clk_freq_hz : natural := 10_000_000;
        baud_rate   : natural := 115_200
    );
    port (
        clk      : in std_logic;
        rst      : in std_logic;
        tx_start : in std_logic;
        tx_byte  : in std_logic_vector(7 downto 0);
        tx       : out std_logic;
        tx_busy  : out std_logic
    );
end entity uart_tx;

architecture rtl of uart_tx is
    constant clks_per_bit : natural := clk_freq_hz / baud_rate;

    type state_type is (
        idle,  -- Waiting for tx_start
        start, -- Sending the start bit
        data,  -- Sending the eight data bits
        stop   -- Sending the stop bit
    );

    signal state     : state_type                          := idle;
    signal clk_count : integer range 0 to clks_per_bit - 1 := 0;
    signal bit_index : integer range 0 to 7                := 0;
    signal tx_data   : std_logic_vector(7 downto 0)        := (others => '0');
    signal tx_reg    : std_logic                           := '1';
    signal busy_reg  : std_logic                           := '0';

begin
    
    -- Drive the outputs
    tx      <= tx_reg;
    tx_busy <= busy_reg;

    p_uart_tx : process (clk, rst)
    begin
        if rst = '1' then
            clk_count <= 0;
            bit_index <= 0;
            tx_reg    <= '1';
            busy_reg  <= '0';
            state     <= idle;
        elsif rising_edge(clk) then
            case state is

                    -- Idle state
                when idle =>
                    tx_reg    <= '1';
                    clk_count <= 0;
                    bit_index <= 0;

                    if tx_start = '1' then
                        tx_data  <= tx_byte; -- Capture the byte to send
                        busy_reg <= '1';
                        state    <= start;
                    end if;

                    -- Start state
                when start =>
                    tx_reg <= '0'; -- Drop the line for the start bit

                    if clk_count < clks_per_bit - 1 then -- Hold it for one whole bit
                        clk_count <= clk_count + 1;
                    else
                        clk_count <= 0;
                        state     <= data;
                    end if;

                    -- Data state
                when data =>
                    tx_reg <= tx_data(bit_index); -- Put the current bit on the line

                    if clk_count < clks_per_bit - 1 then -- Hold it for one whole bit
                        clk_count <= clk_count + 1;
                    else
                        clk_count <= 0;

                        if bit_index < 7 then
                            bit_index <= bit_index + 1;
                        else
                            bit_index <= 0;
                            state     <= stop;
                        end if;
                    end if;

                    -- Stop state
                when stop =>
                    tx_reg <= '1'; -- Line back high for the stop bit

                    if clk_count < clks_per_bit - 1 then -- Hold it for one whole bit
                        clk_count <= clk_count + 1;
                    else
                        clk_count <= 0;
                        busy_reg  <= '0'; -- Ready for the next byte
                        state     <= idle;
                    end if;
            end case;
        end if;
    end process p_uart_tx;

end architecture rtl;