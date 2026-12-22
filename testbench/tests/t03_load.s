; t03: LDR nhieu dia chi, du lieu 0 va nhieu mau bit
; .dmem 1 0x12345678
; .dmem 2 0xDEADBEEF
; .dmem 5 0xFFFFFFFF
; .dmem 10 0xCAFEBABE
; .dmem 63 0x5A5A5A5A
        ADD  R1, R0, #40     ; dia chi co so
        LDR  R2, [R0, #0]    ; du lieu 0
        LDR  R3, [R0, #4]
        LDR  R4, [R0, #8]
        LDR  R5, [R1, #0]    ; [R1] = word 10
        LDR  R6, [R0, #252]  ; word cuoi
        LDR  R7, [R1, #212]  ; 40 + 212 = 252
        LDR  R8, [R0, #20]
        ADD  R9, R3, R4      ; dung gia tri vua doc
        LDR  R10, [R1]
done:   B    done
; EXPECT R2 = 0
; EXPECT R3 = 0x12345678
; EXPECT R4 = 0xDEADBEEF
; EXPECT R5 = 0xCAFEBABE
; EXPECT R6 = 0x5A5A5A5A
; EXPECT R7 = 0x5A5A5A5A
; EXPECT R8 = 0xFFFFFFFF
; EXPECT R9 = 0xF0E21567
; EXPECT R10 = 0xCAFEBABE
