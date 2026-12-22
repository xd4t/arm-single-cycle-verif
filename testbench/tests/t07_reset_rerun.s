; t07: reset giua chung, chay lai phai ra cung ket qua
        ADD  R1, R0, #3
        ADD  R2, R0, #4
        ADD  R3, R1, R2
        STR  R3, [R0, #8]
        LDR  R4, [R0, #8]
        SUBS R12, R4, R3
        BEQ  skip
        ADD  R5, R0, #1
skip:   ORR  R6, R4, R1
done:   B    done
; EXPECT R3 = 7
; EXPECT R4 = 7
; EXPECT R5 = 0
; EXPECT R6 = 7
; EXPECT M[8] = 7
