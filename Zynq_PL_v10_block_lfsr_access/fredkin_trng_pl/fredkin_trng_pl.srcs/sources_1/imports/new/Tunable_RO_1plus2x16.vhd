----------------------------------------------------------------------------------
-- Company: 
-- Engineer: 
-- 
-- Create Date: 14.12.2025 23:37:38
-- Design Name: 
-- Module Name: Tunable_RO_1plus2x16 - Behavioral
-- Project Name: 
-- Target Devices: 
-- Tool Versions: 
-- Description: 
-- 
-- Dependencies: 
-- 
-- Revision:
-- Revision 0.01 - File Created
-- Additional Comments:
-- 
----------------------------------------------------------------------------------

library IEEE;
use IEEE.STD_LOGIC_1164.ALL;
use IEEE.NUMERIC_STD.ALL;

entity Tunable_RO_1plus2x16 is
    Port (
        enable      : in  STD_LOGIC;                    -- Başlat/Durdur
        config_sel  : in  STD_LOGIC_VECTOR(3 downto 0); -- 16 farklı uzunluk seçimi (0..15)
        ro_out      : out STD_LOGIC                     -- Osilatör Çıkışı
    );
end Tunable_RO_1plus2x16;

architecture Behavioral of Tunable_RO_1plus2x16 is

    -- Fredkin Gate Bileşeni
    component fredkin_gate is
        Port ( u : in STD_LOGIC; x1 : in STD_LOGIC; x2 : in STD_LOGIC; 
               v : out STD_LOGIC; y1 : out STD_LOGIC; y2 : out STD_LOGIC );
    end component;

    -- Toplam Kapı Sayısı: 1 (Head) + 16*2 (Body) = 33 Kapı
    constant TOTAL_GATES : integer := 33;

    -- İç Bağlantı Telleri (Her kapının çıkışı için bir tel)
-- Başlangıçta hepsini '0' yaparak simülatörün kafasının karışmasını engelliyoruz
    signal w : std_logic_vector(1 to TOTAL_GATES) := (others => '0');    
    
    -- Geri Besleme Sinyali
    signal feedback_signal : std_logic := '0';

    -- Sentez Ayarları (Zincirin koparılmaması için)
    attribute DONT_TOUCH : string;
    attribute ALLOW_COMBINATORIAL_LOOPS : string;
    
    attribute DONT_TOUCH of w : signal is "TRUE";
    attribute ALLOW_COMBINATORIAL_LOOPS of w : signal is "TRUE";
    attribute DONT_TOUCH of feedback_signal : signal is "TRUE";
    attribute ALLOW_COMBINATORIAL_LOOPS of feedback_signal : signal is "TRUE";

begin

    -- =================================================================
    -- 1. KAFA KISMI (HEAD STAGE) - STAGE 1
    -- =================================================================
    -- Bu kapı Enable sinyali ile kontrol edilir.
    -- Enable=1 -> Inverter, Enable=0 -> Output 0
    Inst_Head: fredkin_gate
    port map (
        u  => feedback_signal, -- Geri besleme buraya girer
        x1 => enable,          -- Kontrol Pini
        x2 => '0',             -- Sabit GND
        v  => open,
        y1 => w(1),            -- 1. Kapının Çıkışı
        y2 => open
    );

    -- =================================================================
    -- 2. GÖVDE KISMI (BODY BLOCKS) - STAGES 2 to 33
    -- =================================================================
    -- Burada 16 blok (32 kapı) oluşturuyoruz.
    -- Hepsi "Sabit Inverter" (A=1, B=0) modundadır.
    
    Gen_Body: for i in 2 to TOTAL_GATES generate
        Inst_Gate: fredkin_gate
        port map (
            u  => w(i-1),      -- Bir önceki kapının çıkışı girişe bağlanır
            x1 => '1',         -- Sabit VDD (Sürekli Inverter)
            x2 => '0',         -- Sabit GND
            v  => open,
            y1 => w(i),        -- Bu kapının çıkışı
            y2 => open
        );
    end generate Gen_Body;

    -- =================================================================
    -- 3. GERİ BESLEME SEÇİCİSİ (FEEDBACK MUX)
    -- =================================================================
    -- config_sel (4 bit) ile 16 farklı noktadan dönüş alıyoruz.
    -- Dönüş noktaları hep TEK sayılardan olmalı: 3, 5, 7, ..., 33
    
    process(config_sel, w)
        variable sel_idx : integer;
    begin
        -- Seçilen indexi integer'a çevir
        sel_idx := to_integer(unsigned(config_sel));
        
        -- Formül: Dönüş Kapısı = 1 (Head) + (Index + 1) * 2
        -- Örn: Sel=0 -> 1 + 1*2 = 3. Kapıdan dön (Uzunluk 3)
        -- Örn: Sel=1 -> 1 + 2*2 = 5. Kapıdan dön (Uzunluk 5)
        -- ...
        -- Örn: Sel=15 -> 1 + 16*2 = 33. Kapıdan dön (Uzunluk 33)
        
        -- Daha basit anlaşılması için Case ile yazalım:
        case sel_idx is
            when 0  => feedback_signal <= w(3);  -- Uzunluk: 3
            when 1  => feedback_signal <= w(5);  -- Uzunluk: 5
            when 2  => feedback_signal <= w(7);  -- Uzunluk: 7
            when 3  => feedback_signal <= w(9);  -- Uzunluk: 9
            when 4  => feedback_signal <= w(11); -- Uzunluk: 11
            when 5  => feedback_signal <= w(13); -- Uzunluk: 13
            when 6  => feedback_signal <= w(15); -- Uzunluk: 15
            when 7  => feedback_signal <= w(17); -- Uzunluk: 17
            when 8  => feedback_signal <= w(19); -- Uzunluk: 19
            when 9  => feedback_signal <= w(21); -- Uzunluk: 21
            when 10 => feedback_signal <= w(23); -- Uzunluk: 23
            when 11 => feedback_signal <= w(25); -- Uzunluk: 25
            when 12 => feedback_signal <= w(27); -- Uzunluk: 27
            when 13 => feedback_signal <= w(29); -- Uzunluk: 29
            when 14 => feedback_signal <= w(31); -- Uzunluk: 31
            when 15 => feedback_signal <= w(33); -- Uzunluk: 33
            when others => feedback_signal <= w(33);
        end case;
    end process;

    -- Çıkış Ataması
    ro_out <= feedback_signal;

end Behavioral;