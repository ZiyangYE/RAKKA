/*
 * Author: LAKKA Copiloted By Opus 4.6
 * Date: 2026-03-11
 * License: BSD 3-Clause
 * See LICENSE at project root for full terms.
 */

/**
 * Test points:
 * 1. Consecutive data dependencies (RAW hazards)
 * 2. 32-bit signed multiply (MUL), division (DIV), and remainder (REM)
 * 3. Rotate-left by 7 bits (ROL 7) and arithmetic right shift (SRA)
 * 4. Memory access (LSU)
 */

volatile int a = 1;
volatile int b = 2;
volatile int checksum = 0x12345678;
volatile int d = 0;
volatile int e = 1;

// Initial test data
volatile int mem_test[8] = {
    0x00000010, 0x00000020, 0x00000030, 0x00000040, 
    0x00000050, 0x00000060, 0x00000070, 0x00000080
};

int main(void) {
    // Run 1000 iterations
    for (int count = 0; count < 1000; count++) {
        
        // 1. Mixed multiply/divide/remainder arithmetic
        int mult_part = a * 13;
        int divisor = (count & 0x7) + 2; 
        int div_part = checksum / divisor; 
        int rem_part = checksum % divisor;

        d = mult_part + div_part - rem_part;
        
        // 2. Rotate left by 7 bits (ROL 7)
        unsigned int u_checksum = (unsigned int)checksum;
        checksum = (int)((u_checksum << 7) | (u_checksum >> 25));

        // 3. Dynamic indexed memory read
        int idx_val = (d < 0) ? -d : d;
        int index = idx_val & 0x7;
        checksum = (checksum ^ d) + (mem_test[index] * 3);
        
        // 4. Arithmetic right-shift mixing
        e = checksum ^ (d >> 3); 
        
        // 5. Store back to memory (count & 0x7 keeps writes in range)
        mem_test[count & 0x7] = e + (a * b);
        
        // 6. State update
        a = (a + 1) & 0xFF;
        b = (b + 3) & 0xFF;
    }

    /**
     * ==========================================================
        * Expected results after 1000 iterations
     * ==========================================================
     * a        : 233          (0x000000E9)
     * b        : 186          (0x000000BA)
     * checksum : 1747985682   (0x68302512)
     * d        : -155950861   (0xF6B460F3)
     * e        : -1763268340  (0x96E6A90C)
        *
        * [Memory dump: mem_test]
     * mem_test[0] : -1923397481  (0x8D5B4897)
     * mem_test[1] : 1942384286   (0x73C66E9E)
     * mem_test[2] : 1024598022   (0x3D122006)
     * mem_test[3] : -852731048   (0xCD2C5B58)
     * mem_test[4] : -1395803238  (0xACCDBB9A)
     * mem_test[5] : -2089360817  (0x8376E24F)
     * mem_test[6] : 1381997248   (0x525F9AC0)
     * mem_test[7] : -1763225884  (0x96E74EE4)
     * ==========================================================
     */

    while(1) {
        // If the live register values exactly match the hex values above,
        // the CPU has passed the arithmetic, logic, and memory-stability checks.
    }

    return 0;
}