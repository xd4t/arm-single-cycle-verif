; t05: BEQ taken / not taken, nhay toi, nhay lui
; BEQ Rn, Rm, L  ==  SUBS R12, Rn, Rm + BEQ L
        ADD  R1, R0, #5      ; bien dem
        ADD  R2, R0, #0      ; tong
        ADD  R3, R0, #0      ; co loi, phai = 0
        SUBS R12, R1, R1
        BEQ  skip1           ; taken, nhay toi
        ADD  R3, R3, #1      ; bi bo qua
skip1:  SUBS R12, R1, R0
        BEQ  bad             ; not taken
        ADD  R4, R0, #7
loop:   ADD  R2, R2, R1      ; 5+4+3+2+1
        SUBS R1, R1, #1
        BEQ  endl
        B    loop            ; nhay lui
endl:   ADD  R8, R0, #0
again:  ADD  R8, R8, #1
        SUBS R12, R8, #1
        BEQ  again           ; BEQ nhay lui 1 lan
        B    done
bad:    ADD  R3, R3, #2
done:   B    done
; EXPECT R1 = 0
; EXPECT R2 = 15
; EXPECT R3 = 0
; EXPECT R4 = 7
; EXPECT R8 = 2
