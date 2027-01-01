--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : spi_master.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Generic SPI master with a single chip select. Sends and receives one
--   byte at a time, MSB first by default. Chip select stays low across
--   bytes until a byte marked as the last one has been sent, so transfers
--   can be any length.
--
--   Set clk_freq_hz to the input clock in hertz, and sclk_freq_hz to the
--   wanted SPI clock in hertz. The SPI clock can be at most half the input
--   clock, and only speeds that divide evenly into it are exact.
--
--   Set spi_mode to match the chip's datasheet:
--
--     Mode | CPOL | CPHA
--      0   |  0   |  0
--      1   |  0   |  1
--      2   |  1   |  0
--      3   |  1   |  1
--
--   Set cs_inactive_clks to the minimum number of input clocks that chip
--   select must stay high between transfers.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity spi_master is
    generic (
        clk_freq_hz      : natural              := 10_000_000;
        sclk_freq_hz     : natural              := 1_000_000;
        spi_mode         : natural range 0 to 3 := 0;
        cs_inactive_clks : natural              := 1;
        lsb_first        : boolean              := false
    );

    port (
        clk : in std_logic;
        rst : in std_logic;

        -- Byte to send
        tx_byte  : in std_logic_vector(7 downto 0);
        tx_dv    : in std_logic;
        tx_last  : in std_logic;
        tx_ready : out std_logic;

        -- Byte received
        rx_byte : out std_logic_vector(7 downto 0);
        rx_dv   : out std_logic;

        -- SPI pins
        sclk : out std_logic;
        mosi : out std_logic;
        miso : in std_logic;
        cs_n : out std_logic
    );
end entity spi_master;

architecture rtl of spi_master is
    -- System clocks per half SPI clock
    constant clks_per_half_bit : natural := clk_freq_hz / (2 * sclk_freq_hz);

    -- Mode as two bits: cpol then cpha
    constant mode_bits : std_logic_vector(1 downto 0) :=
    std_logic_vector(to_unsigned(spi_mode, 2));

    -- SPI clock idles high in modes 2 and 3
    constant cpol : std_logic := mode_bits(1);

    -- Data changes on the leading edge in modes 1 and 3
    constant cpha : std_logic := mode_bits(0);

    -- SPI master states
    type state_type is (
        idle,       -- Wait for a byte to send
        transfer,   -- Shift one byte out on mosi and one in from miso
        cs_inactive -- Hold chip select high for the minimum gap
    );

    signal state     : state_type                               := idle;
    signal clk_count : integer range 0 to clks_per_half_bit - 1 := 0;
    signal bit_index : integer range 0 to 7                     := 0;
    signal shift_reg : std_logic_vector(7 downto 0)             := (others => '0');
    signal last_byte : std_logic                                := '0';
    signal sclk_reg  : std_logic                                := cpol;
    signal cs_count  : integer range 0 to cs_inactive_clks      := 0;
    signal cs_n_reg  : std_logic                                := '1';
    signal mosi_reg  : std_logic                                := '0';
    signal rx_dv_reg : std_logic                                := '0';  

begin

    -- Drive the outputs
    sclk     <= sclk_reg;
    cs_n     <= cs_n_reg;
    mosi     <= mosi_reg;
    rx_byte  <= shift_reg;
    tx_ready <= '1' when state = idle else '0';
    rx_dv <= rx_dv_reg;

    -- Shift bytes out on mosi and in from miso
    p_spi_master : process (clk, rst)
    begin
        if rst = '1' then
            state     <= idle;
            clk_count <= 0;
            bit_index <= 0;
            shift_reg <= (others => '0');
            last_byte <= '0';
            sclk_reg  <= cpol;
            cs_count  <= 0;
            cs_n_reg  <= '1';
            rx_dv_reg <= '0';
            mosi_reg  <= '0';
        elsif rising_edge(clk) then
            rx_dv_reg <= '0';

            case state is
                    -- Wait for a byte to send
                when idle =>
                    if tx_dv = '1' then
                        cs_n_reg  <= '0';
                        shift_reg <= tx_byte;
                        if lsb_first then
                            mosi_reg <= tx_byte(0);
                        else
                            mosi_reg <= tx_byte(7);
                        end if;
                        last_byte <= tx_last;
                        clk_count <= 0;
                        bit_index <= 0;
                        state     <= transfer;
                    end if;

                    -- Shift one byte out on mosi and one in from miso
                when transfer =>
                    if clk_count = clks_per_half_bit - 1 then
                        clk_count <= 0;
                        sclk_reg  <= not sclk_reg;

                        -- Sample miso on one edge, change mosi on the other
                        if (sclk_reg = cpol) = (cpha = '0') then
                            if lsb_first then
                                shift_reg <= miso & shift_reg(7 downto 1);
                            else
                                shift_reg <= shift_reg(6 downto 0) & miso;
                            end if;
                        else
                            if lsb_first then
                                mosi_reg <= shift_reg(0);
                            else
                                mosi_reg <= shift_reg(7);
                            end if;
                        end if;

                        -- Trailing edge ends a bit
                        if sclk_reg /= cpol then
                            if bit_index = 7 then
                                rx_dv_reg <= '1';
                                if last_byte = '1' then
                                    cs_n_reg <= '1';
                                    cs_count <= cs_inactive_clks;
                                    state    <= cs_inactive;
                                else
                                    state <= idle;
                                end if;
                            else
                                bit_index <= bit_index + 1;
                            end if;
                        end if;
                    else
                        clk_count <= clk_count + 1;
                    end if;

                    -- Hold chip select high for the minimum gap
                when cs_inactive =>
                    if cs_count > 0 then
                        cs_count <= cs_count - 1;
                    else
                        state <= idle;
                    end if;
            end case;
        end if;
    end process p_spi_master;

end architecture rtl;