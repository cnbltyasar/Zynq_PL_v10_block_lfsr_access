library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity deserializer is
    Port (
        clk          : in  std_logic;
        rst          : in  std_logic;
        serial_in    : in  std_logic;
        parallel_out : out std_logic_vector(0 to 31);
        data_valid   : out std_logic
    );
end deserializer;

architecture Behavioral of deserializer is
    signal shift_reg     : std_logic_vector(31 downto 0) := (others => '0');
    signal bit_counter   : unsigned(4 downto 0) := (others => '0');
    signal valid_reg     : std_logic := '0';
    signal latched_data  : std_logic_vector(31 downto 0) := (others => '0');
begin

    process(clk, rst)
    begin
        if rst = '1' then
            shift_reg     <= (others => '0');
            bit_counter   <= (others => '0');
            valid_reg     <= '0';
            latched_data  <= (others => '0');
        elsif rising_edge(clk) then
            shift_reg <=  shift_reg(30 downto 0)& serial_in;
            bit_counter <= bit_counter + 1;

            if bit_counter = "11111" then
                valid_reg <= '1';
                latched_data <= shift_reg(30 downto 0)& serial_in;  -- Veriyi kaydet
            else
                valid_reg <= '0';
            end if;
        end if;
    end process;

    parallel_out(0 to 31) <= latched_data;
    data_valid   <= valid_reg;

end Behavioral;
