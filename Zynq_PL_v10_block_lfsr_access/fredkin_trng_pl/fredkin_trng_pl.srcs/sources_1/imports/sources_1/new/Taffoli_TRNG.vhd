library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity TwoDim_Tunable_TRNG is
    Generic ( NUM_ROWS : integer := 64 );
    Port (
        clk_i      : in  STD_LOGIC;
        rst_i      : in  STD_LOGIC;
        user_input : in  STD_LOGIC_VECTOR(31 downto 0);
        trng_o     : out STD_LOGIC
    );
end TwoDim_Tunable_TRNG;

architecture Behavioral of TwoDim_Tunable_TRNG is

    component Tunable_RO_1plus2x16 is
        Port (
            enable     : in  std_logic;
            config_sel : in  std_logic_vector(3 downto 0);
            ro_out     : out std_logic
        );
    end component;

    component DFF is
        Port ( clk, rst, din : in std_logic; dout : out std_logic );
    end component;

    signal ro_raw     : std_logic_vector(0 to NUM_ROWS-1);
    signal ro_sync1   : std_logic_vector(0 to NUM_ROWS-1);
    signal ro_sync2   : std_logic_vector(0 to NUM_ROWS-1);
    signal ro_prev    : std_logic_vector(0 to NUM_ROWS-1);

    signal lfsr_reg   : std_logic_vector(31 downto 0) := x"DEADBEEF";

    attribute dont_touch : string;
    attribute keep       : string;

    attribute dont_touch of ro_raw   : signal is "true";
    attribute dont_touch of ro_sync2 : signal is "true";
    attribute keep       of ro_raw   : signal is "true";

begin

    ------------------------------------------------------------------
    -- RING OSCILLATORS
    ------------------------------------------------------------------
    GEN_RO : for i in 0 to NUM_ROWS-1 generate
        signal en : std_logic;
    begin
        en <= user_input(0);

        U_RO : Tunable_RO_1plus2x16
            port map (
                enable     => en,
                config_sel => user_input(6 downto 3),
                ro_out     => ro_raw(i)
            );

        D1 : DFF port map (clk_i, rst_i, ro_raw(i),  ro_sync1(i));
        D2 : DFF port map (clk_i, rst_i, ro_sync1(i), ro_sync2(i));
    end generate;

    ------------------------------------------------------------------
    -- LFSR (ONLY FOR SAMPLING DECISION)
    ------------------------------------------------------------------
    process(clk_i, rst_i)
        variable fb : std_logic;
    begin
        if rst_i = '1' then
            lfsr_reg <= x"DEADBEEF";
        elsif falling_edge(clk_i) then
            fb := lfsr_reg(31) xor lfsr_reg(21) xor lfsr_reg(1) xor lfsr_reg(0);
            lfsr_reg <= lfsr_reg(30 downto 0) & fb;
        end if;
    end process;

    ------------------------------------------------------------------
    -- TRUE ENTROPY EXTRACTION (TEMPORAL XOR)
    ------------------------------------------------------------------
    process(clk_i, rst_i)
        variable acc : std_logic;
        variable sel : integer;
    begin
        if rst_i = '1' then
            ro_prev <= (others => '0');
            trng_o  <= '0';

        elsif rising_edge(clk_i) then
            sel := to_integer(unsigned(lfsr_reg(5 downto 0))); -- 0..63

            acc := ro_sync2(sel) xor ro_prev(sel);
            ro_prev(sel) <= ro_sync2(sel);

            trng_o <= acc;
        end if;
    end process;

end Behavioral;
