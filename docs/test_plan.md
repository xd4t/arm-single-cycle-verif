# Test Plan – ARM single-cycle

## 1. Chiến lược

- 8 chương trình assembly trong `testbench/tests/` (t00–t07), dịch bằng `tools/asm.py`, chạy tuần tự trong `tb_top.sv`.
- Mỗi chu kỳ (negedge): so cờ NZCV, `pc, instr, regwrite, memwrite, pc_next`, thêm `wa3, wd3` khi ghi thanh ghi và `adr, wdata` khi ghi bộ nhớ, với Reference Model.
- Cuối test: so R0–R14 và 64 word dmem với Reference Model (cycle −1), so giá trị `EXPECT` tính tay trong file `.s` (cycle −2).
- **Tiêu chí PASS chung**: test không có dòng `[FAIL]`, không timeout (gặp `done: B done` trước 300 chu kỳ), dòng `TEST <tên>: PASS`.

Tín hiệu quan sát (ký hiệu dùng trong bảng): PC, Instr, RW = RegWrite, WA3, WD3 = Result, MW = MemWrite, ADR = DataAdr, WD = WriteData, PCN = PCNext, NZCV.

## 2. Test case

### t00_book – chương trình mẫu trong sách

| ID | Mục tiêu | Lệnh | Expected | Tín hiệu | PASS khi |
|---|---|---|---|---|---|
| TC01 | Chạy đúng chương trình mẫu của sách | toàn bộ `t00_book.s` | M[100] = 7 | MW, ADR, WD | EXPECT M[100] = 7 |
| TC02 | Đọc R15 = PC + 8 | `SUB R0, R15, R15` | R0 = 0 | WD3 | wd3 = 0 |
| TC03 | Ghi R15 bằng lệnh DP | `ADD R15, R15, R0` | PC nhảy tới PC + 8, bỏ qua `ADD R2, R0, #14` | PCN | pc_next đúng ref model |
| TC04 | Lệnh điều kiện khác EQ | `BGE AROUND`, `ADDLT R7, R5, #1` | BGE taken (12 − 7 > 0); ADDLT chạy (3 − 5 < 0) → R7 = 12 | PCN, RW, NZCV | khớp ref model |

### t01_add_sub – ADD/SUB

| ID | Mục tiêu | Lệnh | Expected | Tín hiệu | PASS khi |
|---|---|---|---|---|---|
| TC05 | Toán hạng 0 | `ADD R1, R0, #0`; `ADD R3, R2, #0` | R1 = 0, R3 = 25 | WA3, WD3 | wd3 đúng |
| TC06 | Hai toán hạng bằng nhau | `SUB R4, R2, R3` | R4 = 0 | WD3 | R4 = 0 |
| TC07 | Kết quả âm | `SUB R6, R5, R2` (10 − 25) | R6 = 0xFFFFFFF1 | WD3 | EXPECT R6 |
| TC08 | Âm + dương = 0 | `ADD R8, R6, R7` | R8 = 0 | WD3 | EXPECT R8 |
| TC09 | Tràn dương (V) | `ADDS R10, R9, #1` (0x7FFFFFFF + 1) | R10 = 0x80000000, N = 1, V = 1 | WD3, NZCV | cờ khớp ref |
| TC10 | Tràn âm (V) | `SUBS R12, R11, #1` (0x80000000 − 1) | R12 = 0x7FFFFFFF, V = 1 | WD3, NZCV | cờ khớp ref |
| TC11 | Nhớ C, kết quả 0 | `ADDS R14, R13, #1` (0xFFFFFFFF + 1) | R14 = 0, Z = 1, C = 1 | NZCV | cờ khớp ref |
| TC12 | Giá trị biên −1 + −1 | `ADD R1, R13, R13` | R1 = 0xFFFFFFFE | WD3 | EXPECT R1 |

### t02_logic – AND/ORR

| ID | Mục tiêu | Lệnh | Expected | Tín hiệu | PASS khi |
|---|---|---|---|---|---|
| TC13 | Bit xen kẽ | `AND R7, R1, R2`; `ORR R8, R1, R2` (AAAA…/5555…) | 0 ; 0xFFFFFFFF | WD3 | khớp |
| TC14 | Toàn 1 / toàn 0 | `AND R9, R1, R3`; `AND R11, R3, R0`; `ORR R12, R0, R0` | 0xAAAAAAAA; 0; 0 | WD3 | khớp |
| TC15 | Chỉ một toán hạng có bit 1 | `AND R13, R4, R0`; `ORR R14, R5, R0`; `ORR R7, R6, R0` | 0; 0x80000000; 0x100 | WD3 | EXPECT R7, R14 |
| TC16 | Immediate + cờ logic | `AND R11, R1, #0xFF`; `ORR R12, R4, #0x80`; `ANDS`/`ORRS` | 0xAA; 0x81; Z = 1; N = 1 | WD3, NZCV | EXPECT R11, R12 |

### t03_load – LDR

| ID | Mục tiêu | Lệnh | Expected | Tín hiệu | PASS khi |
|---|---|---|---|---|---|
| TC17 | Đọc dữ liệu 0 | `LDR R2, [R0, #0]` | R2 = 0 | ADR, WD3 | EXPECT R2 |
| TC18 | Nhiều địa chỉ, nhiều mẫu | `LDR R3..R8` tại 4, 8, 20, 40, 252 | 0x12345678, 0xDEADBEEF, 0xFFFFFFFF, 0xCAFEBABE, 0x5A5A5A5A | ADR, WD3, WA3 | khớp |
| TC19 | Base + offset, `[Rn]` không offset | `LDR R7, [R1, #212]`; `LDR R10, [R1]` | 0x5A5A5A5A; 0xCAFEBABE | ADR | adr = 252 / 40 |
| TC20 | Dùng ngay giá trị vừa đọc | `ADD R9, R3, R4` | R9 = 0xF0E21567 | WD3 | EXPECT R9 |

### t04_store – STR

| ID | Mục tiêu | Lệnh | Expected | Tín hiệu | PASS khi |
|---|---|---|---|---|---|
| TC21 | Ghi nhiều địa chỉ | `STR R1, [R0, #0]` … `STR R2, [R0, #252]` | M[0] = 0x11, M[100] = 0xFF, M[252] = 0x22 | MW, ADR, WD | memwrite/adr/wdata khớp |
| TC22 | Ghi đè và đọc lại | `STR R3, [R0, #4]` rồi `LDR R5, [R0, #4]` | R5 = 0xFF, M[4] = 0xFF | MW, WD3 | EXPECT R5, M[4] |
| TC23 | Ghi giá trị 0 | `STR R0, [R4, #8]`; `LDR R8, [R4, #8]` | M[108] = 0, R8 = 0 | WD | EXPECT M[108] |

### t05_branch – BEQ / B

| ID | Mục tiêu | Lệnh | Expected | Tín hiệu | PASS khi |
|---|---|---|---|---|---|
| TC24 | BEQ taken, nhảy tới (Rn == Rm) | `SUBS R12, R1, R1`; `BEQ skip1` | PCN = 0x18, `ADD R3` bị bỏ | PCN, NZCV | R3 = 0 |
| TC25 | BEQ not-taken (Rn ≠ Rm) | `SUBS R12, R1, R0`; `BEQ bad` | PCN = PC + 4 | PCN | R3 = 0, R4 = 7 |
| TC26 | Vòng lặp nhảy lùi bằng B | `loop … B loop` | R2 = 15, R1 = 0 | PCN | EXPECT R2, R1 |
| TC27 | BEQ nhảy lùi | `BEQ again` | R8 = 2 | PCN | EXPECT R8 |

### t06_integration – tích hợp

| ID | Mục tiêu | Lệnh | Expected | Tín hiệu | PASS khi |
|---|---|---|---|---|---|
| TC28 | Chuỗi lệnh theo ví dụ của đề: ADD → SUB → AND → ORR → STR → LDR → BEQ | dòng 1–10 của `t06_integration.s` | R3 = 19, R4 = 12, R5 = 0, R6 = R7 = 0x1F, M[100] = 0x1F, R10 = 0 (BEQ taken) | tất cả | khớp ref + EXPECT |
| TC29 | Vòng lặp cộng dồn mảng 5 phần tử bằng LDR + BEQ + B | `sum:` … `STR R11, [R0, #104]` | R11 = M[104] = 0x105 | ADR, WD3, PCN | EXPECT R11, M[104] |

### t07_reset_rerun – reset

| ID | Mục tiêu | Lệnh | Expected | Tín hiệu | PASS khi |
|---|---|---|---|---|---|
| TC30 | Reset khởi động | reset 2 chu kỳ | PC = 0 sau reset | PC | pc = 0 ở chu kỳ đầu |
| TC31 | Reset giữa chừng | chạy 4 lệnh, bật reset | PC về 0 ngay (bất đồng bộ) | PC | check `pc_after_reset` |
| TC32 | Chạy lại sau reset | chạy lại toàn bộ | trạng thái cuối giống lần chạy 1 | regfile, dmem | các check `rerun` (cycle −3) |

## 3. Truy vết tới yêu cầu đề (Phần III)

| Nhóm của đề | Yêu cầu tối thiểu | Test case |
|---|---|---|
| ADD / SUB | toán hạng 0, bằng nhau, dương/âm, biên, ghi đúng Rd | TC05–TC12, TC02 |
| AND / OR | toàn 0, toàn 1, xen kẽ, một toán hạng có bit 1 | TC13–TC16 |
| LD | ≥ 2 địa chỉ, dữ liệu 0 và nhiều mẫu, đúng Rd | TC17–TC20 |
| ST | nhiều giá trị/địa chỉ, ghi đè, đọc lại | TC21–TC23 |
| BEQ | bằng/khác nhau, taken/not-taken, PC đúng | TC24–TC27, TC28 |
| Integration | đủ 7 lệnh, dùng kết quả lệnh trước, LD/ST + BEQ | TC01, TC28, TC29 |
| Reset / Sequential | reset khởi động, chạy liên tiếp, reset rồi chạy lại | TC30–TC32 |

## 4. Coverage item → test

Theo `testbench/coverage.sv` (28 mục, in ra `coverage_summary.txt`):

| Coverage item | Test chính |
|---|---|
| ADD, SUB, SUBS, AND, ORR, LDR, STR, BEQ, B | t00 (đủ cả), t01, t02, t03, t04, t05 |
| BEQ taken / BEQ not taken | TC24 / TC25 |
| nhánh tới / nhánh lùi | TC24 / TC26, TC27 |
| toán hạng = 0 | TC05, TC14 |
| 2 toán hạng bằng nhau / khác nhau | TC06 / hầu hết các test |
| toán hạng 0xFFFFFFFF | TC11, TC12, TC14 |
| mẫu bit xen kẽ AAAA/5555 | TC13 |
| số âm | TC07, TC09, TC10 |
| AND/ORR 1 bit với 0 | TC15 |
| tràn số (V) | TC09, TC10 |
| nhớ (C) khi cộng | TC11 |
| ≥ 2 địa chỉ LDR khác nhau | TC18 |
| ≥ 2 địa chỉ STR khác nhau | TC21 |
| STR ghi đè cùng địa chỉ | TC22, TC23 |
| LDR đọc giá trị 0 | TC17 |
| chương trình tích hợp | t00, t06 |
| reset giữa chừng | TC31 |

Kết quả hiện tại: 8/8 test PASS, 2661 checks, 0 errors, coverage 28/28.
