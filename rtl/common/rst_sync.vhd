--------------------------------------------------------------------------------
-- Project : GPSDO FPGA
-- File    : rst_sync.vhd
-- Author  : Sammy Jaber
--
-- Description:
--   Asserts reset immediately and releases in step with the clock.
--------------------------------------------------------------------------------    

library ieee;
use ieee.std_logic_1164.all;

entity rst_sync is
    port (
        clk     : in std_logic;
        rst_in  : in std_logic;
        rst_out : out std_logic
    );
end entity rst_sync;

architecture rtl of rst_sync is

    signal rst_ff                 : std_logic_vector(1 downto 0) := "11"; -- Two flop synzchronizer
    attribute async_reg           : string;
    attribute async_reg of rst_ff : signal is "TRUE";

begin
    p_rst_sync : process (clk, rst_in)
    begin
        if rst_in = '1' then
            rst_ff <= "11";
        elsif rising_edge(clk) then
            rst_ff(0) <= '0';
            rst_ff(1) <= rst_ff(0);
        end if;
    end process p_rst_sync;

    rst_out <= rst_ff(1);

end architecture rtl;