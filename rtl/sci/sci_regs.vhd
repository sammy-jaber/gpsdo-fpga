--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : sci_regs.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Holds the SCI registers, decodes the address and returns read data.
--   See docs/sci_protocol.md for the register map.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity sci_regs is
    port (
        clk           : in std_logic;
        rst           : in std_logic;
        dac_value     : in unsigned(19 downto 0);
        locked        : in std_logic;
        reg_addr      : in std_logic_vector(7 downto 0);
        reg_wdata     : in std_logic_vector(31 downto 0);
        reg_wr        : in std_logic;
        addr_ok       : out std_logic;
        addr_writable : out std_logic;
        reg_rdata     : out std_logic_vector(31 downto 0);
        pps_width_us  : out unsigned(18 downto 0)
    );
end entity sci_regs;

architecture rtl of sci_regs is
    constant id_value : std_logic_vector(31 downto 0) := x"47505344"; -- "GPSD"

    signal pps_width_reg : unsigned(18 downto 0) := to_unsigned(100000, 19); -- 100 ms default

begin
    pps_width_us <= pps_width_reg;

    addr_ok <= '1' when reg_addr = x"00" or reg_addr = x"01" else
        '0';
    addr_writable <= '1' when reg_addr = x"01" else
        '0';

    reg_rdata <= id_value when reg_addr = x"00" else
        std_logic_vector(resize(pps_width_reg, 32)) when reg_addr = x"01" else
        (others => '0');

    p_reg_write : process (clk, rst)
    begin
        if rst = '1' then
            pps_width_reg <= to_unsigned(100_000, 19); -- 100 ms default

        elsif rising_edge(clk) then
            if reg_wr = '1' and reg_addr = x"01" then
                pps_width_reg <= unsigned(reg_wdata(18 downto 0));
            end if;
        end if;
    end process p_reg_write;

end architecture rtl;