library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity mmcm_freq_measure is
    Port (
        clk          : in  std_logic;
        rst          : in  std_logic;
        mmcm_locked  : in  std_logic;
        lock_cycles  : out unsigned(31 downto 0)
    );
end mmcm_freq_measure;

architecture Behavioral of mmcm_freq_measure is
    signal mmcm_locked_sync : std_logic := '0';
    signal lock_cycles_s    : unsigned(31 downto 0) := (others => '0');
begin

    -- 1-flip-flop synchronizer
    sync_proc: process(clk)
    begin
        if rising_edge(clk) then
            if rst = '1' then
                mmcm_locked_sync <= '0';
            else
                mmcm_locked_sync <= mmcm_locked;
            end if;
        end if;
    end process;

    measure_proc: process(clk)
        variable v_locked_prev : std_logic := '0';
        variable v_counter     : unsigned(31 downto 0) := (others => '0');
        variable v_measuring   : std_logic := '0';
        variable v_latched     : unsigned(31 downto 0) := (others => '0');
    begin
        if rising_edge(clk) then
            if rst = '1' then
                v_locked_prev := '0';
                v_counter     := (others => '0');
                v_measuring   := '0';
                v_latched     := (others => '0');
            else
                -- detect edges
                if v_locked_prev = '0' and mmcm_locked_sync = '1' then
                    -- Rising edge -> start measuring, output 0
                    v_counter   := (others => '0');
                    v_measuring := '1';
                    v_latched   := (others => '0');
                elsif v_locked_prev = '1' and mmcm_locked_sync = '0' then
                    -- Falling edge -> latch counter +1
                    if v_measuring = '1' then
                        v_counter := v_counter + 1;  -- son clock ekle
                    end if;
                    v_latched   := v_counter;
                    v_measuring := '0';
                elsif v_measuring = '1' then
                    -- ölçüm sırasında counter artışı
                    v_counter := v_counter + 1;
                end if;

                v_locked_prev := mmcm_locked_sync;
                lock_cycles_s <= v_latched;
            end if;
        end if;
    end process;

    lock_cycles <= lock_cycles_s;

end Behavioral;
