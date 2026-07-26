library IEEE;
use IEEE.STD_LOGIC_1164.ALL;

entity DFF is
    Port (
        clk  : in  std_logic;     -- sampling clock (e.g., 100 MHz)
        rst  : in  std_logic;     -- synchronous reset
        din  : in  std_logic;     -- data input (e.g., RO output)
        dout : out std_logic      -- sampled output
    );
end DFF;

architecture Behavioral of DFF is
    signal q : std_logic := '0';
begin

    process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                q <= '0';
            else
                q <= din;
            end if;
        end if;
    end process;

    dout <= q;

end Behavioral;
