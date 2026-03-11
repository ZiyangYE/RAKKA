; Author: LAKKA Copiloted By Opus 4.6
; Date: 2026-03-11
; License: BSD 3-Clause
; See LICENSE at project root for full terms.

; --- Stack setup (set to 256 bytes) ---
Stack_Size      EQU     0x00000100      ; 256 Bytes

                AREA    STACK, NOINIT, READWRITE, ALIGN=3
Stack_Mem       SPACE   Stack_Size
__initial_sp    ; stack top

; --- Vector table (including HardFault and NMI) ---
                AREA    RESET, DATA, READONLY
                EXPORT  __Vectors
                EXPORT  __initial_sp

__Vectors       DCD     __initial_sp               ; 0: stack pointer
                DCD     Reset_Handler              ; 1: reset
                DCD     NMI_Handler                ; 2: non-maskable interrupt
                DCD     HardFault_Handler          ; 3: hard fault handler
                DCD     0                          ; 4: reserved
                DCD     0                          ; 5: reserved
                DCD     0                          ; 6: reserved
                DCD     0                          ; 7: reserved
                DCD     0                          ; 8: reserved
                DCD     0                          ; 9: reserved
                DCD     0                          ; 10: reserved
                DCD     SVC_Handler                ; 11: supervisor call
                DCD     0                          ; 12: reserved
                DCD     0                          ; 13: reserved
                DCD     PendSV_Handler             ; 14: pendable service
                DCD     SysTick_Handler            ; 15: SysTick

; --- Reset handler ---
                AREA    |.text|, CODE, READONLY
                THUMB
                IMPORT  __main
                EXPORT  Reset_Handler

Reset_Handler   PROC
                EXPORT  Reset_Handler             [WEAK]
                
                ; Initialize SP explicitly in case hardware does not do it
                LDR     R0, =__initial_sp
                MOV     SP, R0
                
                ; Branch to main
                LDR     R0, =__main
                BX      R0
                ENDP

; --- Default exception handlers (prevent silent fall-through) ---
; Use [WEAK] so C code can override these handlers.

NMI_Handler     PROC
                EXPORT  NMI_Handler                [WEAK]
                B       .
                ENDP

HardFault_Handler PROC
                EXPORT  HardFault_Handler          [WEAK]
                B       .                          ; Stay here so faults are easy to catch during debug
                ENDP

SVC_Handler     PROC
                EXPORT  SVC_Handler                [WEAK]
                B       .
                ENDP

PendSV_Handler  PROC
                EXPORT  PendSV_Handler             [WEAK]
                B       .
                ENDP

SysTick_Handler PROC
                EXPORT  SysTick_Handler            [WEAK]
                B       .
                ENDP

                ALIGN
                END                                ; Assembly files must end with END