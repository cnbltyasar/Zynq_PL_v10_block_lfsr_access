#include <stdio.h>
#include <xgpio_l.h>
#include "platform.h"
#include "xil_printf.h"
#include "xparameters.h"
#include "xaxidma.h"
#include "xgpio.h"
#include "xil_io.h"
#include "xil_cache.h"
#include <string.h>

// --- KONFİGÜRASYON ---
#define TARGET_FREQ      111 // Virgüllü hedef frekans
#define RO_LENGTH        4       // RO kademe ayarı
#define TOTAL_CHUNKS     50   // Toplanacak paket sayısı
#define CHUNK_SIZE       4095    // Her paketteki kelime sayısı
#define MAX_DMA_RETRY    5          
#define REPORT_INTERVAL  500     

// DDR Bellek Adresi
#define DDR_STORAGE_BASE 0x10000000
#define CLK_CFG_SR      (XPAR_XCLK_WIZ_0_BASEADDR + 0x04)

XAxiDma AxiDma;
XGpio gpio_trng_ctrl;

// Fonksiyon Prototipleri
void ClockWizard_SetFrequency(float freq);
void calculateClockParameters(float user_freq, uint32_t *D, uint32_t *M, uint32_t *M_F, uint32_t *D0, uint32_t *D0_F, float ref);
u32 pack_trng_ctrl(u8 enable, u8 pattern, u8 length, u8 active_rows);
int count_set_bits(u32 n);
int custom_round(float number);

int main() {
    int Status;
    XAxiDma_Config *CfgPtr;
    u32 *DdrPtr = (u32 *)DDR_STORAGE_BASE;
    
    init_platform();

    // 1. Donanım Başlatma
    XGpio_Initialize(&gpio_trng_ctrl, XPAR_XGPIO_0_BASEADDR);
    CfgPtr = XAxiDma_LookupConfig(XPAR_XAXIDMA_0_BASEADDR);
    XAxiDma_CfgInitialize(&AxiDma, CfgPtr);

    // 2. Saat Ayarı
    ClockWizard_SetFrequency(TARGET_FREQ);
    for(volatile int k=0; k<2000000; k++); 

    if(!(Xil_In32(CLK_CFG_SR) & 0x01)) {
        int f_int = (int)TARGET_FREQ;
        int f_dec = (int)((TARGET_FREQ - f_int) * 100);
        xil_printf("ERROR: Clock NOT Locked at %d.%02d MHz!\n\r", f_int, f_dec);
        return XST_FAILURE;
    }

    // 3. TRNG Başlatma
    u32 config_word = pack_trng_ctrl(1, 0, RO_LENGTH, 20);
    XGpio_SetDataDirection(&gpio_trng_ctrl, 1, 0x00);
    XGpio_DiscreteWrite(&gpio_trng_ctrl, 1, config_word);

    // --- FAZ 1: DDR'A KESİNTİSİZ VERİ TOPLAMA ---
    xil_printf("\n\r=== PHASE 1: COLLECTING DATA TO DDR ===\n\r");
    
    for (int chunk = 0; chunk < TOTAL_CHUNKS; chunk++) {
        u32 *current_chunk_ptr = DdrPtr + (chunk * CHUNK_SIZE);
        int retry = 0;
        int chunk_ok = 0;

        while(retry < MAX_DMA_RETRY && !chunk_ok) {
            if (XAxiDma_Busy(&AxiDma, XAXIDMA_DEVICE_TO_DMA)) {
                XAxiDma_Reset(&AxiDma);
                while(!XAxiDma_ResetIsDone(&AxiDma));
            }

            Xil_DCacheFlushRange((UINTPTR)current_chunk_ptr, CHUNK_SIZE * 4);
            Status = XAxiDma_SimpleTransfer(&AxiDma, (UINTPTR)current_chunk_ptr, CHUNK_SIZE * 4, XAXIDMA_DEVICE_TO_DMA);
            
            int timeout = 10000000;
            while(XAxiDma_Busy(&AxiDma, XAXIDMA_DEVICE_TO_DMA) && timeout > 0) timeout--;

            if (timeout > 0) {
                chunk_ok = 1;
                Xil_DCacheInvalidateRange((UINTPTR)current_chunk_ptr, CHUNK_SIZE * 4);
            } else { retry++; }
        }
        if((chunk + 1) % 10 == 0) xil_printf("."); 
    }

    // --- FAZ 2: ANALİZ VE UART DÖKÜMÜ (TARAMA KODUNA BENZETİLDİ) ---
    xil_printf("\n\r=== PHASE 2: DUMPING RAW DATA (NO FILTERING) ===\n\r");
    
    long long total_ones = 0;
    long long total_zeros = 0;
    int total_words = 0;

    for (int chunk = 0; chunk < TOTAL_CHUNKS; chunk++) {
        u32 *current_chunk_ptr = DdrPtr + (chunk * CHUNK_SIZE);
        
        for (int i = 0; i < CHUNK_SIZE; i++) {
            u32 val = current_chunk_ptr[i];
            
            // TARAMA KODU MANTIĞI: Filtre yok, her biti say.
            int ones = count_set_bits(val);
            total_ones += ones;
            total_zeros += (32 - ones);
            total_words++;

            // Periyodik Raporlama
            if (total_words % REPORT_INTERVAL == 0) {
                long long current_total_bits = total_ones + total_zeros;
                float ratio = ((float)total_ones / current_total_bits) * 100.0f;
                xil_printf("\n\r# PROGRESS | Words: %d | Ratio: %%%d.%02d\n\r", 
                           total_words, (int)ratio, (int)(ratio*100)%100);
            }

            // Raw Hex Datayı Bas
            xil_printf("0x%08X\n", val);
        }
    }

    // FINAL RAPOR (Tarama Tablosu Formatında Ek Bilgilerle)
    long long final_bits = total_ones + total_zeros;
    float final_ratio = ((float)total_ones / final_bits) * 100.0f;
    
    xil_printf("\n=== FINAL COLLECTION REPORT (RAW) ===\n");
    xil_printf("Total 1s   : %lld\n", total_ones);
    xil_printf("Total 0s   : %lld\n", total_zeros);
    xil_printf("Final Ratio: %%%d.%02d\n", (int)final_ratio, (int)(final_ratio*100)%100);
    xil_printf("Total Bits : %lld\n", final_bits);

    XGpio_DiscreteWrite(&gpio_trng_ctrl, 1, 0x00);
    cleanup_platform();
    return 0;
}

// --- YARDIMCI FONKSİYONLAR (DOKUNULMADI) ---

void calculateClockParameters(float user_freq, uint32_t *DIVCLK_DIVIDE, uint32_t *CLKFBOUT_MULT, uint32_t *CLKFBOUT_FRAC, uint32_t *CLKOUT0_DIVIDE, uint32_t *CLKOUT0_FRAC, float reference_freq) {
    *DIVCLK_DIVIDE = 5;
    if (user_freq > 100) {
        float full_divider = 2.5f;
        *CLKOUT0_DIVIDE = (uint32_t)full_divider;
        float frac_divider = full_divider - *CLKOUT0_DIVIDE;
        *CLKOUT0_FRAC = custom_round(frac_divider * 1000 / 125) * 125;
        float full_multiplier = (user_freq * (*DIVCLK_DIVIDE) * full_divider) / reference_freq;
        *CLKFBOUT_MULT = (uint32_t)full_multiplier;
        float frac_multiplier = full_multiplier - *CLKFBOUT_MULT;
        *CLKFBOUT_FRAC = custom_round(frac_multiplier * 1000 / 125) * 125;
    } else {
        float full_multiplier = ((user_freq * (*DIVCLK_DIVIDE)) / reference_freq) * 10;
        *CLKFBOUT_MULT = (uint32_t)full_multiplier;
        float frac_multiplier = full_multiplier - *CLKFBOUT_MULT;
        *CLKFBOUT_FRAC = custom_round(frac_multiplier * 1000 / 125) * 125;
        float full_divider = ((float)*CLKFBOUT_MULT + (float)(*CLKFBOUT_FRAC) / 1000) * reference_freq / (user_freq * (*DIVCLK_DIVIDE));
        *CLKOUT0_DIVIDE = (uint32_t)full_divider;
        float frac_divider = full_divider - (*CLKOUT0_DIVIDE);
        *CLKOUT0_FRAC = custom_round(frac_divider * 1000 / 125) * 125;
    }
    if (*CLKOUT0_FRAC > 875) *CLKOUT0_FRAC = 875;
    if (*CLKFBOUT_FRAC > 875) *CLKFBOUT_FRAC = 875;
}

void ClockWizard_SetFrequency(float freq) {
    uint32_t D, M, M_F, D0, D0_F;
    calculateClockParameters(freq, &D, &M, &M_F, &D0, &D0_F, 100.0f);
    Xil_Out32(XPAR_XCLK_WIZ_0_BASEADDR + 0x200, (D & 0xFF) | ((M & 0xFF) << 8) | ((M_F & 0x3FF) << 16));
    Xil_Out32(XPAR_XCLK_WIZ_0_BASEADDR + 0x208, (D0 & 0xFF) | ((D0_F & 0x3FF) << 8));
    Xil_Out32(XPAR_XCLK_WIZ_0_BASEADDR + 0x25C, 0x3);
}

u32 pack_trng_ctrl(u8 enable, u8 pattern, u8 length, u8 active_rows) {
    return (enable & 0x01) | ((pattern & 0x03) << 1) | ((length & 0x0F) << 3) | ((active_rows & 0x3F) << 7);
}

int count_set_bits(u32 n) {
    int count = 0;
    while (n > 0) { n &= (n - 1); count++; }
    return count;
}

int custom_round(float number) {
    int integer_part = (int)number;
    float fractional_part = number - (float)integer_part;
    return (fractional_part >= 0.5f) ? (integer_part + 1) : integer_part;
}