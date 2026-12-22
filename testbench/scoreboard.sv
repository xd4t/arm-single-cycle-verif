// scoreboard.sv - so sanh DUT voi reference model, thong ke PASS/FAIL

module scoreboard;

  integer checks, errors;            // cua test hien tai
  integer total_checks, total_errors;
  integer tests_run, tests_failed;
  integer i;

  initial begin
    total_checks = 0;
    total_errors = 0;
    tests_run    = 0;
    tests_failed = 0;
  end

  task start_test();
    checks = 0;
    errors = 0;
  endtask

  task check(input integer fd, input string name, input integer cycle,
             input string field, input [31:0] exp, input [31:0] got);
    checks = checks + 1;
    if (exp !== got) begin
      errors = errors + 1;
      $fdisplay(fd, "[FAIL] %s cycle=%0d field=%s exp=%08h got=%08h", name, cycle, field, exp, got);
      $display("[FAIL] %s cycle=%0d field=%s exp=%08h got=%08h", name, cycle, field, exp, got);
    end
  endtask

  // so sanh tung lenh, chi so cac truong co y nghia
  task compare_step(input integer fd, input string name, input integer cycle);
    check(fd, name, cycle, "dia chi ngoai bo nho (pc)",   0, tb_top.refm.e_oob_pc);
    check(fd, name, cycle, "dia chi ngoai bo nho (data)", 0, tb_top.refm.e_oob_mem);
    check(fd, name, cycle, "pc",       tb_top.refm.e_pc,       tb_top.mon.m_pc);
    check(fd, name, cycle, "instr",    tb_top.refm.e_instr,    tb_top.mon.m_instr);
    check(fd, name, cycle, "regwrite", tb_top.refm.e_regwrite, tb_top.mon.m_regwrite);
    check(fd, name, cycle, "memwrite", tb_top.refm.e_memwrite, tb_top.mon.m_memwrite);
    check(fd, name, cycle, "pc_next",  tb_top.refm.e_pcnext,   tb_top.mon.m_pcnext);
    if (tb_top.refm.e_regwrite) begin
      check(fd, name, cycle, "wa3", tb_top.refm.e_wa3, tb_top.mon.m_wa3);
      check(fd, name, cycle, "wd3", tb_top.refm.e_wd3, tb_top.mon.m_wd3);
    end
    if (tb_top.refm.e_memwrite) begin
      check(fd, name, cycle, "adr",   tb_top.refm.e_adr,   tb_top.mon.m_adr);
      check(fd, name, cycle, "wdata", tb_top.refm.e_wdata, tb_top.mon.m_wdata);
    end
  endtask

  // so trang thai cuoi: regfile + dmem
  task compare_final(input integer fd, input string name);
    for (i = 0; i < 15; i = i + 1)
      check(fd, name, -1, $sformatf("R%0d", i), tb_top.refm.R[i], tb_top.dut.arm.dp.rf.rf[i]);
    for (i = 0; i < 64; i = i + 1)
      check(fd, name, -1, $sformatf("M[%0d]", i*4), tb_top.refm.mem[i], tb_top.dut.dmem.RAM[i]);
  endtask

  // so voi gia tri mong doi viet tay trong file .s
  task compare_expect(input integer fd, input string name, input string exp_file);
    integer ef, r;
    integer idx;
    logic [31:0] val;
    byte kind;
    ef = $fopen(exp_file, "r");
    if (ef == 0) begin
      $fdisplay(fd, "[WARN] khong mo duoc %s", exp_file);
      return;
    end
    while (!$feof(ef)) begin
      r = $fscanf(ef, "%c %d %h\n", kind, idx, val);
      if (r == 3) begin
        if (kind == "R")
          check(fd, name, -2, $sformatf("expect R%0d", idx), val, tb_top.dut.arm.dp.rf.rf[idx]);
        else
          check(fd, name, -2, $sformatf("expect M[%0d]", idx), val, tb_top.dut.dmem.RAM[idx/4]);
      end
    end
    $fclose(ef);
  endtask

  task end_test(input integer fd, input string name);
    tests_run    = tests_run + 1;
    total_checks = total_checks + checks;
    total_errors = total_errors + errors;
    if (errors != 0) tests_failed = tests_failed + 1;
    $fdisplay(fd, "TEST %s: %s (%0d checks, %0d errors)", name, (errors == 0) ? "PASS" : "FAIL", checks, errors);
    $display("TEST %s: %s (%0d checks, %0d errors)", name, (errors == 0) ? "PASS" : "FAIL", checks, errors);
  endtask

  task summary(input integer fd);
    $fdisplay(fd, "==== TONG KET: %0d test, %0d FAIL, %0d checks, %0d errors ====",
              tests_run, tests_failed, total_checks, total_errors);
    $display("==== TONG KET: %0d test, %0d FAIL, %0d checks, %0d errors ====",
             tests_run, tests_failed, total_checks, total_errors);
    if (tests_failed == 0) begin
      $fdisplay(fd, "ALL TESTS PASSED");
      $display("ALL TESTS PASSED");
    end else begin
      $fdisplay(fd, "SOME TESTS FAILED");
      $display("SOME TESTS FAILED");
    end
  endtask

endmodule
