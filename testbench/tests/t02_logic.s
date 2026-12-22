; t02: AND/ORR voi cac mau bit
; .dmem 0 0xAAAAAAAA
; .dmem 1 0x55555555
; .dmem 2 0xFFFFFFFF
; .dmem 3 0x00000001
; .dmem 4 0x80000000
; .dmem 5 0x00000100
        LDR  R1, [R0, #0]
        LDR  R2, [R0, #4]
        LDR  R3, [R0, #8]
        LDR  R4, [R0, #12]
        LDR  R5, [R0, #16]
        LDR  R6, [R0, #20]
        AND  R7, R1, R2      ; AAAA & 5555 = 0
        ORR  R8, R1, R2      ; = FFFFFFFF
        AND  R9, R1, R3      ; AAAA & FFFF
        ORR  R10, R2, R0     ; 1 toan hang = 0
        AND  R11, R3, R0     ; FFFF & 0
        ORR  R12, R0, R0     ; 0 | 0
        AND  R13, R4, R0     ; 1 & 0
        ORR  R14, R5, R0     ; 80000000 | 0
        STR  R7, [R0, #32]
        STR  R9, [R0, #36]
        STR  R11, [R0, #40]
        STR  R13, [R0, #44]
        ORR  R7, R6, R0      ; 100 | 0
        AND  R8, R3, R3      ; bang nhau
        ANDS R9, R1, R2      ; Z = 1
        ORRS R10, R1, R2     ; N = 1
        AND  R11, R1, #0xFF  ; immediate
        ORR  R12, R4, #0x80
        AND  R13, R5, R4     ; 2 bit khac vi tri
done:   B    done
; EXPECT R7 = 0x100
; EXPECT R8 = 0xFFFFFFFF
; EXPECT R9 = 0
; EXPECT R10 = 0xFFFFFFFF
; EXPECT R11 = 0xAA
; EXPECT R12 = 0x81
; EXPECT R13 = 0
; EXPECT R14 = 0x80000000
; EXPECT M[32] = 0
; EXPECT M[36] = 0xAAAAAAAA
; EXPECT M[40] = 0
; EXPECT M[44] = 0
