library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity serializer is
    Port (
        clk         : in  std_logic;
        rst         : in  std_logic;
        serial_out  : out std_logic
    );
end serializer;

architecture Behavioral of serializer is
    signal bit_counter  : unsigned(4 downto 0) := (others => '0');
    signal data_counter : unsigned(31 downto 0) := (others => '0');
begin

    process(clk, rst)
    begin
        if rst = '1' then
            bit_counter <= (others => '0');
        elsif rising_edge(clk) then
            if bit_counter = "11111" then
                bit_counter <= (others => '0');
            else
                bit_counter <= bit_counter + 1;
            end if;
        end if;
    end process;

    process(clk, rst)
    begin
        if rst = '1' then
            data_counter <= (others => '0');
        elsif rising_edge(clk) then
            if bit_counter = "11111" then
                data_counter <= data_counter + 1;
            end if;
        end if;
    end process;

    serial_out <= std_logic(data_counter(31 - to_integer(bit_counter)));

end Behavioral;

