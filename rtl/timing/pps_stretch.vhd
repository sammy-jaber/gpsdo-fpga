--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : pps_stretch.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Stretches the one-clock PPS to a set width in microseconds.
--------------------------------------------------------------------------------

library ieee;
use ieee.std_logic_1164.all;
use ieee.numeric_std.all;

entity pps_stretch is
    port (
        clk          : in std_logic;
        rst          : in std_logic;
        pps_in       : in std_logic;
        pps_width_us : in unsigned(18 downto 0);
        pps_out      : out std_logic
    );
end entity pps_stretch;

architecture rtl of pps_stretch is

    signal prescaler     : unsigned(3 downto 0)  := (others => '0'); -- One microsecond tick counter
    signal width_count   : unsigned(18 downto 0) := (others => '0'); -- Microseconds elapsed in pulse
    signal pps_stretched : std_logic             := '0';             -- Registered stretched PPS output

begin
    p_pps_stretch : process (clk, rst)
    begin
        if rst = '1' then
            prescaler     <= (others => '0');
            width_count   <= (others => '0');
            pps_stretched <= '0';

        elsif rising_edge(clk) then
            if pps_in = '1' then
                prescaler   <= (others => '0');
                width_count <= (others => '0');
                -- Width of zero turns the output off.
                if pps_width_us /= 0 then 
                    pps_stretched <= '1';
                end if;

            elsif pps_stretched = '1' then
                if width_count >= pps_width_us then -- Safety net if the setting is lowered mid-pulse
                    pps_stretched <= '0';

                elsif prescaler = 9 then
                    width_count <= width_count + 1;

                    if width_count + 1 = pps_width_us then
                        pps_stretched <= '0';
                    end if;

                    prescaler <= (others => '0');
                else
                    prescaler <= prescaler + 1;
                end if;
            end if;
        end if;
    end process p_pps_stretch;

    pps_out <= pps_stretched;

end architecture rtl;