library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity axi_stream_source_core is
    Port (
        clk           : in  std_logic;  -- AXI / DMA clock
        clk_trng      : in  std_logic;  -- TRNG sampling clock
        reset         : in  std_logic;
        user_input    : in  std_logic_vector(31 downto 0);
        m_axis_tdata  : out std_logic_vector(31 downto 0);
        m_axis_tkeep  : out std_logic_vector(3 downto 0);
        m_axis_tlast  : out std_logic;
        m_axis_tvalid : out std_logic;
        m_axis_tready : in  std_logic;
        state_reg     : out std_logic_vector(2 downto 0)
    );
end axi_stream_source_core;

architecture Behavioral of axi_stream_source_core is

    -- Internal signals for AXI slave interface
    signal s_axis_tdata   : std_logic_vector(31 downto 0);
    signal s_axis_tkeep   : std_logic_vector(3 downto 0);
    signal s_axis_tlast   : std_logic;
    signal s_axis_tvalid  : std_logic;
    signal s_axis_tready  : std_logic;

    -- TRNG'den çıkan ham 1 bitlik veri
    signal trng_bit_wire  : std_logic;

    -- FSM internals
    type state_type is (init, SetSlaveTready, CheckSlaveTvalid, ProcessTdata, CheckTlast);
    signal current_state : state_type := init;
    signal tdata_reg     : std_logic_vector(31 downto 0) := (others => '0');
    signal tlast_reg     : std_logic := '0';

    -- TRNG Modül Tanımı
    component TwoDim_Tunable_TRNG is
        Generic (
            NUM_ROWS : integer := 64
        );
        Port (
            clk_i      : in  STD_LOGIC;
            rst_i      : in  STD_LOGIC;
            user_input : in  STD_LOGIC_VECTOR(31 downto 0);
            trng_o     : out STD_LOGIC
        );
    end component;

    -- Deserializer component
    component deserializer
        Port (
            clk          : in  std_logic;
            rst          : in  std_logic;
            serial_in    : in  std_logic;
            parallel_out : out std_logic_vector(31 downto 0);
            data_valid   : out std_logic
        );
    end component;

begin

    ------------------------------------------------------------------
    -- TRNG bitstream source
    U_TRNG: TwoDim_Tunable_TRNG
        port map (
            clk_i      => clk_trng,
            rst_i      => reset,
            user_input => user_input,
            trng_o     => trng_bit_wire
        );

    ------------------------------------------------------------------
    -- Deserializer: collects 32 bits into a word
    U_DESERIALIZER: deserializer
        port map (
            clk          => clk,
            rst          => reset,
            serial_in    => trng_bit_wire,
            parallel_out => s_axis_tdata,
            data_valid   => s_axis_tvalid
        );

    -- Assign fixed values to tkeep and tlast
    s_axis_tkeep <= "1111";
    s_axis_tlast <= '0';
    
    -- DÜZELTME: m_axis_tlast sadece burada sürülüyor.
    -- Process içindeki atama kaldırıldı.
    m_axis_tlast <= tlast_reg;

    -- FSM process
    process(clk, reset)
    begin
        if reset = '1' then
            current_state <= init;
            tdata_reg     <= (others => '0');
            tlast_reg     <= '0';
            s_axis_tready <= '0';
            m_axis_tdata  <= (others => '0');
            m_axis_tkeep  <= (others => '0');
            -- m_axis_tlast <= '0';  <-- BU SATIR SİLİNDİ (Çakışma önlendi)
            m_axis_tvalid <= '0';     
        elsif rising_edge(clk) then
            -- Default assignment to prevent accidental latches
            m_axis_tvalid <= '0';

            case current_state is
                when init =>
                    s_axis_tready <= '0';
                    current_state <= SetSlaveTready;

                when SetSlaveTready =>
                    s_axis_tready <= '1';
                    current_state <= CheckSlaveTvalid;

                when CheckSlaveTvalid =>
                    -- Valid yüksekse ve keep tamamsa veriyi kap
                    if s_axis_tkeep = "1111" and s_axis_tvalid = '1' then
                        s_axis_tready <= '0';
                        tdata_reg     <= s_axis_tdata;
                        tlast_reg     <= s_axis_tlast;
                        current_state <= ProcessTdata;
                    else
                        current_state <= CheckSlaveTvalid;
                    end if;

                when ProcessTdata =>
                    m_axis_tdata  <= tdata_reg;
                    m_axis_tkeep  <= "1111";
                    m_axis_tvalid <= '1';
                    
                    -- Ready gelirse bir sonraki duruma geç
                    if m_axis_tready = '1' then
                        current_state <= CheckTlast;
                    else
                        current_state <= ProcessTdata;
                    end if;

                when CheckTlast =>
                    if tlast_reg = '1' then
                        current_state <= init;
                    elsif m_axis_tready = '1' then
                        current_state <= SetSlaveTready;
                    else
                        current_state <= CheckTlast;
                    end if;
            end case;
        end if;
    end process;

    -- Debug: expose current FSM state
    with current_state select
        state_reg <= "000" when init,
                     "001" when SetSlaveTready,
                     "010" when CheckSlaveTvalid,
                     "011" when ProcessTdata,
                     "100" when CheckTlast,
                     "000" when others;

end Behavioral;