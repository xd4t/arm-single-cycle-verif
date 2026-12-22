README_RUN - cach chay testbench ARM single-cycle

1. Yeu cau
  - ModelSim - Intel FPGA Starter Edition 2020.1 (de yeu cau tuong thich 10.5b; code chi dung SV co ban, chua chay thu tren 10.5b). vlog/vsim phai co trong PATH.
  - Python 3 (chi can khi muon dich lai file .s thanh .hex).

2. Cau truc
  project/            ma nguon DUT: single_cycle_arm_ch7.sv + imem.sv cua thay (khong sua), top.sv, dmem.sv tu viet
  testbench/*.sv      tb_top, bug_inject (loi gia lap bang force), driver, monitor, reference_model, scoreboard, coverage
  testbench/tests/    chuong trinh test .s va file .hex da dich san
  testbench/tools/    asm.py
  testbench/results/  log ket qua
  run.do              script chay

3. Chay (tai thu muc goc, noi co run.do)
  vsim -c -do run.do
  Ket qua:
    testbench/results/simulation.log        log tung chu ky + PASS/FAIL tung test
    testbench/results/coverage_summary.txt  bang coverage
  Cuoi log phai co: "ALL TESTS PASSED".

4. Chay GUI xem waveform
  vsim -do "do run.do gui"
  Script tu nap testbench/wave.do roi run -all.

5. Bug injection
  vsim -c -do "do run.do BUG_1"     (BUG_1 .. BUG_5)
  Log ghi vao testbench/results/BUG_1_simulation.log.
  Loi duoc cai bang `force` trong testbench/bug_inject.sv, khong sua file RTL cua thay.
  BUG_1 AND/ORR dao nhau trong ALU
  BUG_2 BEQ bo qua co Z
  BUG_3 STR khong bat MemWrite
  BUG_4 ghi nham thanh ghi (Rd le bi ghi vao Rd-1; sua mang rf sau canh clock, khong force wa3)
  BUG_5 lenh nhanh khong nhay
  Tong hop ket qua: testbench/results/bug_injection.log

6. Dich lai .hex
  python testbench/tools/asm.py testbench/tests/t01_add_sub.s
  python testbench/tools/asm.py --all testbench/tests
  Moi file .s sinh ra: <ten>.hex (imem), <ten>_dmem.hex (dmem), <ten>_exp.txt.
  Trong file .s:
    ; .dmem <word> <gia tri>    gia tri ban dau cua dmem
    ; EXPECT R3 = 19            gia tri cuoi cua thanh ghi
    ; EXPECT M[100] = 0x1F      gia tri cuoi cua o nho (dia chi byte)
  Chuong trinh phai ket thuc bang "done: B done".
  Lenh dau tien nen la lenh chay lai nhieu lan van ra cung ket qua
  (vd ADD R1, R0, #3), vi no duoc thuc thi ca trong luc reset.

7. Doc log
  Moi test co bang: time cycle pc instr rw wa3 wd3 mw adr wdata pc_next.
  Dong loi co dang:
    [FAIL] <test> cycle=<n> field=<truong> exp=<ky vong> got=<DUT>
  cycle >= 0 : so sanh tung lenh voi reference model
  cycle = -1 : so trang thai cuoi (R0..R14, dmem)
  cycle = -2 : so voi gia tri EXPECT trong file .s
  cycle = -3 : t07, so ket qua chay lai sau reset
  Cuoi moi test: "TEST <ten>: PASS/FAIL (x checks, y errors)".
  Nen xem dong FAIL dau tien, cac dong sau thuong la loi lan truyen.
