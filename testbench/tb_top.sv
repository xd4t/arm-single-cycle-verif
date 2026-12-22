// tb_top.sv - testbench chinh: chay lan luot cac chuong trinh test

module tb_top;

  logic clk, reset;
  logic [31:0] WriteData, DataAdr;
  logic        MemWrite;

  top dut (clk, reset, WriteData, DataAdr, MemWrite);

  // anh xa tin hieu DUT, neu RTL doi ten chi can sua o day
  wire [31:0] s_pc       = dut.arm.PC;
  wire [31:0] s_instr    = dut.arm.Instr;
  wire        s_regwrite = dut.arm.RegWrite;
  wire [3:0]  s_wa3      = dut.arm.dp.rf.wa3;
  wire [31:0] s_wd3      = dut.arm.dp.Result;
  wire        s_memwrite = dut.MemWrite;
  wire [31:0] s_adr      = dut.DataAdr;
  wire [31:0] s_wdata    = dut.WriteData;
  wire [31:0] s_pcnext   = dut.arm.dp.PCNext;
  wire [3:0]  s_flags    = dut.arm.ctrl.cl.Flags;

  bug_inject      bug  ();   // chi co tac dung khi bien dich voi +define+BUG_n
  driver          drv  ();
  reference_model refm ();
  scoreboard      sb   ();
  coverage        cov  ();
  monitor         mon  (clk, s_pc, s_instr, s_regwrite, s_wa3, s_wd3,
                        s_memwrite, s_adr, s_wdata, s_pcnext);

  // clock 10 ns
  initial clk = 0;
  always #5 clk = ~clk;

  localparam MAX_CYCLES = 300;
  localparam DONE_INSTR = 32'hEAFFFFFE;   // done: B done

  string  testdir, resdir;
  integer logf, covf;
  integer cycle;
  logic [31:0] snap_r[0:14];
  logic [31:0] snap_m[0:63];
  integer k;

  // nap chuong trinh cho ca DUT va ref model
  task setup(input string name);
    drv.clear_dut();
    refm.clear_all();
    drv.load_program({testdir, name, ".hex"}, {testdir, name, "_dmem.hex"});
    refm.load({testdir, name, ".hex"}, {testdir, name, "_dmem.hex"});
  endtask

  // chay tu PC hien tai den khi gap "B done" (hoac het max_cyc)
  task run_cycles(input string name, input integer max_cyc, output logic finished);
    integer n;
    finished = 0;
    n = 0;
    while (!finished && n < max_cyc) begin
      @(negedge clk);
      mon.sample(logf, cycle);
      // co NZCV hien tai (truoc khi chay lenh nay)
      sb.check(logf, name, cycle, "flags", {refm.N, refm.Z, refm.C, refm.V}, s_flags);
      refm.step();
      sb.compare_step(logf, name, cycle);
      cov.sample();
      if (mon.m_instr == DONE_INSTR) finished = 1;
      if (sb.errors > 20) begin
        $fdisplay(logf, "qua nhieu loi, dung test %s", name);
        finished = 1;
      end
      cycle = cycle + 1;
      n = n + 1;
    end
  endtask

  task run_test(input string name, input integer is_integ);
    logic fin;
    $fdisplay(logf, "");
    $fdisplay(logf, "===== %s =====", name);
    mon.header(logf);
    sb.start_test();
    setup(name);
    refm.reset_state();
    cycle = 0;
    drv.apply_reset(2);
    run_cycles(name, MAX_CYCLES, fin);
    if (!fin) sb.check(logf, name, cycle, "timeout", 1, 0);
    sb.compare_final(logf, name);
    sb.compare_expect(logf, name, {testdir, name, "_exp.txt"});
    if (is_integ) cov.c_integ = cov.c_integ + 1;
    sb.end_test(logf, name);
  endtask

  // t07: chay het -> chup trang thai -> reset giua chung -> chay lai
  task run_reset_test(input string name);
    logic fin;
    $fdisplay(logf, "");
    $fdisplay(logf, "===== %s =====", name);
    mon.header(logf);
    sb.start_test();
    setup(name);
    refm.reset_state();
    cycle = 0;
    drv.apply_reset(2);

    // lan 1
    run_cycles(name, MAX_CYCLES, fin);
    if (!fin) sb.check(logf, name, cycle, "timeout", 1, 0);
    for (k = 0; k < 15; k = k + 1) snap_r[k] = dut.arm.dp.rf.rf[k];
    for (k = 0; k < 64; k = k + 1) snap_m[k] = dut.dmem.RAM[k];

    // lan 2: reset sau 4 lenh
    $fdisplay(logf, "-- reset giua chung --");
    refm.reset_state();
    drv.apply_reset(2);
    run_cycles(name, 4, fin);
    @(negedge clk);
    reset = 1;
    #1;
    sb.check(logf, name, cycle, "pc_after_reset", 0, dut.arm.PC);
    cov.c_reset_mid = cov.c_reset_mid + 1;
    refm.reset_state();
    drv.apply_reset(2);

    // lan 3: chay lai tu dau
    run_cycles(name, MAX_CYCLES, fin);
    if (!fin) sb.check(logf, name, cycle, "timeout", 1, 0);
    for (k = 0; k < 15; k = k + 1)
      sb.check(logf, name, -3, $sformatf("rerun R%0d", k), snap_r[k], dut.arm.dp.rf.rf[k]);
    for (k = 0; k < 64; k = k + 1)
      sb.check(logf, name, -3, $sformatf("rerun M[%0d]", k*4), snap_m[k], dut.dmem.RAM[k]);
    sb.compare_final(logf, name);
    sb.compare_expect(logf, name, {testdir, name, "_exp.txt"});
    sb.end_test(logf, name);
  endtask

  initial begin
    reset = 1;
    $timeformat(-9, 0, "", 7);   // %t in ra ns
    if (!$value$plusargs("TESTDIR=%s", testdir)) testdir = "testbench/tests/";
    if (!$value$plusargs("RESDIR=%s", resdir))   resdir  = "testbench/results/";
    logf = $fopen({resdir, "simulation.log"}, "w");
    covf = $fopen({resdir, "coverage_summary.txt"}, "w");
    $fdisplay(logf, "ARM single-cycle verification log");
    $fdisplay(logf, "cycle -1: kiem tra trang thai cuoi, -2: gia tri EXPECT, -3: so sanh chay lai");

    run_test("t00_book", 1);
    run_test("t01_add_sub", 0);
    run_test("t02_logic", 0);
    run_test("t03_load", 0);
    run_test("t04_store", 0);
    run_test("t05_branch", 0);
    run_test("t06_integration", 1);
    run_reset_test("t07_reset_rerun");

    $fdisplay(logf, "");
    sb.summary(logf);
    cov.report(covf);
    $fclose(logf);
    $fclose(covf);
    $finish;
  end

endmodule
