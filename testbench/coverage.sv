// coverage.sv - dem coverage thu cong (khong dung covergroup)

module coverage;

  // lenh
  integer c_add, c_sub, c_subs, c_and, c_orr, c_ldr, c_str, c_b, c_beq;
  // nhanh
  integer c_beq_taken, c_beq_not, c_br_fwd, c_br_bwd;
  // toan hang
  integer c_zero, c_equal, c_diff, c_allone, c_altbit, c_neg, c_onehot, c_ovf, c_carry;
  // bo nho
  logic [63:0] ld_addr, st_addr, st_twice;
  integer c_ld_zero;
  // chuong trinh
  integer c_integ, c_reset_mid;
  integer i;

  task clear();
    c_add = 0; c_sub = 0; c_subs = 0; c_and = 0; c_orr = 0;
    c_ldr = 0; c_str = 0; c_b = 0; c_beq = 0;
    c_beq_taken = 0; c_beq_not = 0; c_br_fwd = 0; c_br_bwd = 0;
    c_zero = 0; c_equal = 0; c_diff = 0; c_allone = 0; c_altbit = 0;
    c_neg = 0; c_onehot = 0; c_ovf = 0; c_carry = 0;
    ld_addr = 0; st_addr = 0; st_twice = 0; c_ld_zero = 0;
    c_integ = 0; c_reset_mid = 0;
  endtask

  initial clear();

  function logic is_onehot(input [31:0] x);
    is_onehot = (x != 0) && ((x & (x - 1)) == 0);
  endfunction

  function logic is_alt(input [31:0] x);
    is_alt = (x == 32'hAAAAAAAA) || (x == 32'h55555555);
  endfunction

  // lay thong tin tu reference model sau moi lenh
  task sample();
    logic [31:0] a, b, ins;
    integer w;
    a   = tb_top.refm.e_a;
    b   = tb_top.refm.e_b;
    ins = tb_top.refm.e_instr;
    case (tb_top.refm.e_kind)
      0: c_add = c_add + 1;
      1: if (tb_top.refm.e_s) c_subs = c_subs + 1; else c_sub = c_sub + 1;
      2: c_and = c_and + 1;
      3: c_orr = c_orr + 1;
      4: begin
           c_ldr = c_ldr + 1;
           w = tb_top.refm.e_adr[7:2];
           ld_addr[w] = 1;
           if (tb_top.refm.e_wd3 == 0) c_ld_zero = c_ld_zero + 1;
         end
      5: begin
           c_str = c_str + 1;
           w = tb_top.refm.e_adr[7:2];
           if (st_addr[w]) st_twice[w] = 1;
           st_addr[w] = 1;
         end
      6: begin
           if (tb_top.refm.e_cond == 4'h0) begin
             c_beq = c_beq + 1;
             if (tb_top.refm.e_condok) c_beq_taken = c_beq_taken + 1;
             else                      c_beq_not   = c_beq_not + 1;
           end else
             c_b = c_b + 1;
           if (tb_top.refm.e_condok && ins[23:0] != 24'hFFFFFE) begin
             if (ins[23]) c_br_bwd = c_br_bwd + 1;
             else         c_br_fwd = c_br_fwd + 1;
           end
         end
    endcase
    if (tb_top.refm.e_kind <= 3) begin
      if (a == 0 || b == 0)                  c_zero   = c_zero + 1;
      if (a == b)                            c_equal  = c_equal + 1;
      else                                   c_diff   = c_diff + 1;
      if (a == 32'hFFFFFFFF || b == 32'hFFFFFFFF) c_allone = c_allone + 1;
      if (is_alt(a) || is_alt(b))            c_altbit = c_altbit + 1;
      if (a[31] || b[31])                    c_neg    = c_neg + 1;
      if (tb_top.refm.e_kind >= 2 && ((is_onehot(a) && b == 0) || (is_onehot(b) && a == 0)))
        c_onehot = c_onehot + 1;
      if (tb_top.refm.e_kind <= 1 && tb_top.refm.e_v) c_ovf   = c_ovf + 1;
      if (tb_top.refm.e_kind == 0 && tb_top.refm.e_c) c_carry = c_carry + 1;
    end
  endtask

  function integer count_bits(input [63:0] x);
    integer k;
    count_bits = 0;
    for (k = 0; k < 64; k = k + 1) count_bits = count_bits + x[k];
  endfunction

  integer n_item, n_hit;

  task item(input integer fd, input string name, input integer cnt, input integer need);
    n_item = n_item + 1;
    if (cnt >= need) n_hit = n_hit + 1;
    $fdisplay(fd, "  %-34s %5d   %s", name, cnt, (cnt >= need) ? "COVERED" : "NOT COVERED");
  endtask

  task report(input integer fd);
    n_item = 0;
    n_hit  = 0;
    $fdisplay(fd, "COVERAGE SUMMARY");
    $fdisplay(fd, "-- lenh --");
    item(fd, "ADD", c_add, 1);
    item(fd, "SUB", c_sub, 1);
    item(fd, "SUBS (dung cho BEQ Rn,Rm)", c_subs, 1);
    item(fd, "AND", c_and, 1);
    item(fd, "ORR", c_orr, 1);
    item(fd, "LDR", c_ldr, 1);
    item(fd, "STR", c_str, 1);
    item(fd, "BEQ", c_beq, 1);
    item(fd, "B", c_b, 1);
    $fdisplay(fd, "-- nhanh --");
    item(fd, "BEQ taken", c_beq_taken, 1);
    item(fd, "BEQ not taken", c_beq_not, 1);
    item(fd, "nhanh toi", c_br_fwd, 1);
    item(fd, "nhanh lui", c_br_bwd, 1);
    $fdisplay(fd, "-- toan hang ALU --");
    item(fd, "toan hang = 0", c_zero, 1);
    item(fd, "2 toan hang bang nhau", c_equal, 1);
    item(fd, "2 toan hang khac nhau", c_diff, 1);
    item(fd, "toan hang 0xFFFFFFFF", c_allone, 1);
    item(fd, "mau bit xen ke AAAA/5555", c_altbit, 1);
    item(fd, "so am", c_neg, 1);
    item(fd, "AND/ORR 1 bit voi 0", c_onehot, 1);
    item(fd, "tran so (V)", c_ovf, 1);
    item(fd, "nho (C) khi cong", c_carry, 1);
    $fdisplay(fd, "-- bo nho --");
    item(fd, "so dia chi LDR khac nhau (>=2)", count_bits(ld_addr), 2);
    item(fd, "so dia chi STR khac nhau (>=2)", count_bits(st_addr), 2);
    item(fd, "STR ghi de cung dia chi", count_bits(st_twice), 1);
    item(fd, "LDR doc gia tri 0", c_ld_zero, 1);
    $fdisplay(fd, "-- chuong trinh --");
    item(fd, "chuong trinh tich hop", c_integ, 1);
    item(fd, "reset giua chung", c_reset_mid, 1);
    $fdisplay(fd, "TONG: %0d/%0d muc = %0d%%", n_hit, n_item, (n_hit * 100) / n_item);
  endtask

endmodule
