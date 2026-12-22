; t01: ADD/SUB, toan hang 0, bang nhau, am, bien tran
; .dmem 0 0x7FFFFFFF
; .dmem 1 0x80000000
; .dmem 2 0xFFFFFFFF
        SUB  R0, R0, R0      ; R0 = 0
        ADD  R1, R0, #0      ; 0 + 0
        ADD  R2, R0, #25
        ADD  R3, R2, #0      ; cong voi 0
        SUB  R4, R2, R3      ; bang nhau -> 0
        ADD  R5, R0, #10
        SUB  R6, R5, R2      ; 10 - 25 = -15
        SUB  R7, R2, R5      ; 15
        ADD  R8, R6, R7      ; -15 + 15 = 0
        LDR  R9, [R0, #0]    ; 0x7FFFFFFF
        ADDS R10, R9, #1     ; tran -> 0x80000000
        LDR  R11, [R0, #4]   ; 0x80000000
        SUBS R12, R11, #1    ; tran -> 0x7FFFFFFF
        LDR  R13, [R0, #8]   ; 0xFFFFFFFF
        ADDS R14, R13, #1    ; 0, C = 1
        ADD  R1, R13, R13    ; -1 + -1
        STR  R10, [R0, #16]
        STR  R12, [R0, #20]
        STR  R14, [R0, #24]
done:   B    done
; EXPECT R1 = 0xFFFFFFFE
; EXPECT R2 = 25
; EXPECT R3 = 25
; EXPECT R4 = 0
; EXPECT R6 = 0xFFFFFFF1
; EXPECT R7 = 15
; EXPECT R8 = 0
; EXPECT R10 = 0x80000000
; EXPECT R12 = 0x7FFFFFFF
; EXPECT R14 = 0
; EXPECT M[16] = 0x80000000
; EXPECT M[20] = 0x7FFFFFFF
; EXPECT M[24] = 0
