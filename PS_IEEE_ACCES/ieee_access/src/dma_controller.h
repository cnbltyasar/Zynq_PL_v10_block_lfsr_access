#ifndef SRC_DMA_CONTROLLER_H_
#define SRC_DMA_CONTROLLER_H_

#include "xaxidma.h"
#include "xil_types.h"
#include "xparameters.h"

//-------------------------------------------------------------
// Device Definitions
//-------------------------------------------------------------

#define DMA_DEV_ID          0

// DDR base address auto-select
#ifdef XPAR_PS7_DDR_0_S_AXI_BASEADDR
#define DDR_BASE_ADDR       XPAR_PS7_DDR_0_S_AXI_BASEADDR
#else
#define DDR_BASE_ADDR       0x00000000U  // Default to 0 if no define
#endif

#define MEM_BASE_ADDR       (DDR_BASE_ADDR + 0x01000000) // DDR + 16MB offset

#define TX_BUFFER_BASE      (MEM_BASE_ADDR + 0x00100000) // +1MB offset
#define RX_BUFFER_BASE      (MEM_BASE_ADDR + 0x00300000) // +3MB offset
#define RX_BUFFER_HIGH      (MEM_BASE_ADDR + 0x004FFFFF) // +5MB offset

//-------------------------------------------------------------
// Packet Definitions
//-------------------------------------------------------------

#define MAX_PKT_LEN         0x20
#define MIN_PKT_LEN         0x01
#define NUM_TRANSFERS       1

//-------------------------------------------------------------
// Global Variables
//-------------------------------------------------------------

extern XAxiDma AxiDma;

//-------------------------------------------------------------
// Function Declarations
//-------------------------------------------------------------

int DMA_Init(void);

u32 XAxiDma_MM2Stransfer(XAxiDma *InstancePtr, UINTPTR BuffAddr, u32 Length);
u32 XAxiDma_MM2StransferCnfg(XAxiDma *InstancePtr, UINTPTR BuffAddr);
void XAxiDma_MM2StransferRun(XAxiDma *InstancePtr, u32 Length);

u32 XAxiDma_S2MMtransfer(XAxiDma *InstancePtr, UINTPTR BuffAddr, u32 Length);
u32 XAxiDma_S2MMtransferCnfg(XAxiDma *InstancePtr, UINTPTR BuffAddr);
void XAxiDma_S2MMtransferRun(XAxiDma *InstancePtr, u32 Length);

#endif /* SRC_DMA_CONTROLLER_H_ */
