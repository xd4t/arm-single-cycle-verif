// driver.sv - nap chuong trinh vao DUT va dieu khien reset

module driver;

  integer i;

  // regfile va bo nho trong sach khong co reset nen phai xoa truoc moi test
  task clear_dut();
    for (i = 0; i < 15; i = i + 1) tb_top.dut.arm.dp.rf.rf[i] = 0;
    for (i = 0; i < 64; i = i + 1) begin
      tb_top.dut.imem.RAM[i] = 0;
      tb_top.dut.dmem.RAM[i] = 0;
    end
  endtask

  task load_program(input string prog_file, input string data_file);
    $readmemh(prog_file, tb_top.dut.imem.RAM);
    $readmemh(data_file, tb_top.dut.dmem.RAM);
  endtask

  // giu reset trong n canh len, nha reset ngay sau canh len
  task apply_reset(input integer n);
    tb_top.reset = 1;
    repeat (n) @(posedge tb_top.clk);
    #1 tb_top.reset = 0;
  endtask

endmodule
