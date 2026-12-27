--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci_reply.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Sends the K or E reply to each command. For a good read, it also sends
--   the address echo and the four data bytes, MSB first.
--   See docs/sci_protocol.md for the frame format.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sci_reply is
    port (
        clk       : in std_logic;
        rst       : in std_logic;
        reg_rdata : in std_logic_vector(31 downto 0);
        reg_addr  : in std_logic_vector(7 downto 0);
        cmd_done  : in std_logic; -- Pulses when a command is complete
        cmd_write : in std_logic; -- High for a write, low for a read
        cmd_ok    : in std_logic; -- High for K, low for E
        tx_byte   : out std_logic_vector(7 downto 0);
        tx_start  : out std_logic;
        tx_busy   : in std_logic
    );
end entity sci_reply;

architecture rtl of sci_reply is
    constant reply_ok  : std_logic_vector(7 downto 0) := x"4B"; -- K
    constant reply_err : std_logic_vector(7 downto 0) := x"45"; -- E

    type state_type is (
        idle,       -- Waiting for cmd_done
        send,       -- Starting the next reply byte
        wait_start, -- Waiting for tx_busy to go high
        wait_done   -- Waiting for tx_busy to go low
    );

    signal state        : state_type                    := idle;
    signal reply_index  : integer range 0 to 5          := 0;               -- Which reply byte comes next
    signal reply_last   : integer range 0 to 5          := 0;               -- 0 for K or E alone, 5 for a read
    signal ok_reg       : std_logic                     := '0';             -- Captured cmd_ok, K or E
    signal addr_reg     : std_logic_vector(7 downto 0)  := (others => '0'); -- Address to echo
    signal rdata_reg    : std_logic_vector(31 downto 0) := (others => '0'); -- Read data to send
    signal tx_byte_reg  : std_logic_vector(7 downto 0)  := (others => '0'); -- Byte to the transmitter
    signal tx_start_reg : std_logic                     := '0';             -- Start pulse to the transmitter

begin
    tx_byte  <= tx_byte_reg;
    tx_start <= tx_start_reg;

    p_sci_reply : process (clk, rst)
    begin
        if rst = '1' then
            state        <= idle;
            reply_index  <= 0;
            reply_last   <= 0;
            tx_start_reg <= '0';

        elsif rising_edge(clk) then
            tx_start_reg <= '0'; -- Pulses last one clock

            case state is

                    -- Idle state, captures the command result
                when idle =>
                    reply_index <= 0;

                    if cmd_done = '1' then
                        ok_reg    <= cmd_ok;
                        addr_reg  <= reg_addr;
                        rdata_reg <= reg_rdata;
                        if cmd_ok = '1' and cmd_write = '0' then
                            reply_last <= 5; -- Good read, K plus five bytes
                        else
                            reply_last <= 0; -- K or E alone
                        end if;
                        state <= send;
                    end if;
                    
                    -- Send state, starts the next reply byte
                when send =>
                    case reply_index is
                        when 0 =>
                            if ok_reg = '1' then
                                tx_byte_reg <= reply_ok;
                            else
                                tx_byte_reg <= reply_err;
                            end if;
                        when 1      => tx_byte_reg      <= addr_reg;
                        when 2      => tx_byte_reg      <= rdata_reg(31 downto 24);
                        when 3      => tx_byte_reg      <= rdata_reg(23 downto 16);
                        when 4      => tx_byte_reg      <= rdata_reg(15 downto 8);
                        when others => tx_byte_reg <= rdata_reg(7 downto 0);
                    end case;
                    tx_start_reg <= '1';
                    state        <= wait_start;

                    -- Wait start state, waits for the transmitter to begin
                when wait_start =>
                    if tx_busy = '1' then
                        state <= wait_done;
                    end if;

                    -- Wait done state, then the next byte or back to idle
                when wait_done =>
                    if tx_busy = '0' then
                        if reply_index = reply_last then
                            state <= idle;
                        else
                            reply_index <= reply_index + 1;
                            state       <= send;
                        end if;
                    end if;

            end case;
        end if;
    end process p_sci_reply;

end architecture rtl;