; t04: STR nhieu dia chi, ghi de, doc lai
        ADD  R1, R0, #0x11
        ADD  R2, R0, #0x22
        ADD  R3, R0, #0xFF
        ADD  R4, R0, #100
        STR  R1, [R0, #0]
        STR  R2, [R0, #4]
        STR  R3, [R4, #0]    ; dia chi 100
        STR  R1, [R4, #8]    ; dia chi 108
        STR  R2, [R0, #252]
        STR  R3, [R0, #4]    ; ghi de dia chi 4
        LDR  R5, [R0, #4]
        LDR  R6, [R4, #0]
        LDR  R7, [R0, #0]
        STR  R0, [R4, #8]    ; ghi de bang 0
        LDR  R8, [R4, #8]
        ADD  R9, R5, R7
done:   B    done
; EXPECT R5 = 0xFF
; EXPECT R6 = 0xFF
; EXPECT R7 = 0x11
; EXPECT R8 = 0
; EXPECT R9 = 0x110
; EXPECT M[0] = 0x11
; EXPECT M[4] = 0xFF
; EXPECT M[100] = 0xFF
; EXPECT M[108] = 0
; EXPECT M[252] = 0x22
