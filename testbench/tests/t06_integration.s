; t06: chuong trinh tich hop + cong don mang
; .dmem 8 1
; .dmem 9 2
; .dmem 10 3
; .dmem 11 0x100
; .dmem 12 0xFFFFFFFF
        ADD  R1, R0, #12
        ADD  R2, R0, #7
        ADD  R3, R1, R2      ; 19
        SUB  R4, R3, R2      ; 12
        AND  R5, R3, R1      ; 0x13 & 0x0C = 0
        ORR  R6, R3, R1      ; 0x1F
        STR  R6, [R0, #100]
        LDR  R7, [R0, #100]
        SUBS R12, R7, R6
        BEQ  ok
        ADD  R10, R0, #1     ; khong duoc chay
ok:     ADD  R8, R0, #32     ; con tro mang
        ADD  R9, R0, #5      ; so phan tu
        ADD  R11, R0, #0     ; tong
sum:    LDR  R13, [R8, #0]
        ADD  R11, R11, R13
        ADD  R8, R8, #4
        SUBS R9, R9, #1
        BEQ  fin
        B    sum
fin:    STR  R11, [R0, #104]
done:   B    done
; EXPECT R3 = 19
; EXPECT R4 = 12
; EXPECT R5 = 0
; EXPECT R6 = 0x1F
; EXPECT R7 = 0x1F
; EXPECT R10 = 0
; EXPECT R11 = 0x105
; EXPECT M[100] = 0x1F
; EXPECT M[104] = 0x105
