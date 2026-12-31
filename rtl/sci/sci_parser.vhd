--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci_parser.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Parses peek and poke commands from the UART receiver. Collects the
--   command, address and data bytes, and times out if a command stalls.
--   See docs/sci_protocol.md for the frame format.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sci_parser is
    generic (
        clk_freq_hz : natural := 10_000_000
    );
    port (
        clk           : in std_logic;
        rst           : in std_logic;
        rx_byte       : in std_logic_vector(7 downto 0);
        rx_valid      : in std_logic;
        reg_addr      : out std_logic_vector(7 downto 0);
        reg_wdata     : out std_logic_vector(31 downto 0);
        reg_wr        : out std_logic;
        addr_ok       : in std_logic;  -- High when reg_addr exists
        addr_writable : in std_logic;  -- High when reg_addr can be written
        cmd_done      : out std_logic; -- Pulses when a command is complete
        cmd_write     : out std_logic; -- High for a write, low for a read
        cmd_ok        : out std_logic  -- High for K, low for E
    );
end entity sci_parser;

architecture rtl of sci_parser is
    constant cmd_r        : std_logic_vector(7 downto 0) := x"52";             -- R
    constant cmd_w        : std_logic_vector(7 downto 0) := x"57";             -- W
    constant timeout_clks : natural                      := clk_freq_hz / 100; -- 10 ms

    type state_type is (
        idle,  -- Waiting for R or W
        addr,  -- Waiting for the address byte
        wdata, -- Collecting the four data bytes of a write
        check  -- Checking the address, then K or E
    );

    signal state         : state_type                      := idle;
    signal is_write      : std_logic                       := '0';             -- High for a write, low for a read
    signal byte_index    : integer range 0 to 3            := 0;               -- Which data byte comes next
    signal addr_reg      : std_logic_vector(7 downto 0)    := (others => '0'); -- Register address from the command
    signal wdata_reg     : std_logic_vector(31 downto 0)   := (others => '0'); -- Data collected for a write
    signal timeout_count : integer range 0 to timeout_clks := 0;               -- Clocks since the last byte
    signal wr_reg        : std_logic                       := '0';             -- Write pulse to the registers
    signal done_reg      : std_logic                       := '0';             -- Command complete pulse
    signal ok_reg        : std_logic                       := '0';             -- High for K, low for E

begin

    reg_addr  <= addr_reg;
    reg_wdata <= wdata_reg;
    reg_wr    <= wr_reg;
    cmd_done  <= done_reg;
    cmd_write <= is_write;
    cmd_ok    <= ok_reg;

    p_sci_parser : process (clk, rst)
    begin
        if rst = '1' then
            state         <= idle;
            is_write      <= '0';
            byte_index    <= 0;
            timeout_count <= 0;
            wr_reg        <= '0';
            done_reg      <= '0';
            ok_reg        <= '0';

        elsif rising_edge(clk) then
            wr_reg   <= '0'; -- Pulses last one clock
            done_reg <= '0';

            case state is

                -- Idle state
                when idle =>
                    byte_index    <= 0;
                    timeout_count <= 0;

                    if rx_valid = '1' then
                        if rx_byte = cmd_r then
                            is_write <= '0';
                            state    <= addr;
                        elsif rx_byte = cmd_w then
                            is_write <= '1';
                            state    <= addr;
                        else -- Unknown command
                            ok_reg   <= '0';
                            done_reg <= '1';
                        end if;
                    end if;

                -- Address state
                when addr =>
                    if rx_valid = '1' then
                        addr_reg      <= rx_byte;
                        timeout_count <= 0;
                        if is_write = '1' then
                            state <= wdata;
                        else
                            state <= check;
                        end if;
                    elsif timeout_count = timeout_clks - 1 then -- Command stalled
                        ok_reg   <= '0';
                        done_reg <= '1';
                        state    <= idle;
                    else
                        timeout_count <= timeout_count + 1;
                    end if;

                -- Write data state, four bytes MSB first
                when wdata =>
                    if rx_valid = '1' then
                        wdata_reg     <= wdata_reg(23 downto 0) & rx_byte;
                        timeout_count <= 0;
                        if byte_index = 3 then
                            state <= check;
                        else
                            byte_index <= byte_index + 1;
                        end if;
                    elsif timeout_count = timeout_clks - 1 then -- Command stalled
                        ok_reg   <= '0';
                        done_reg <= '1';
                        state    <= idle;
                    else
                        timeout_count <= timeout_count + 1;
                    end if;

                -- Check state, waits one clock for addr_ok, then reports K or E
                when check =>
                    if addr_ok = '1' and (is_write = '0' or addr_writable = '1') then
                        ok_reg <= '1';
                        wr_reg <= is_write;
                    else
                        ok_reg <= '0';
                    end if;
                    done_reg <= '1';
                    state    <= idle;

            end case;
        end if;
    end process p_sci_parser;

end architecture rtl;