// bug_inject.sv - gia lap loi bang `force`, KHONG sua file RTL cua thay.
// Bien dich voi +define+BUG_n (run.do BUG_n); khong define thi module nay rong.
// Moi loi: tinh gia tri sai vao 1 wire (tu cac tin hieu DUT khong bi force), roi force tin hieu DUT bang wire do.

module bug_inject;
`ifdef BUG_1   // ALU nhan ma dieu khien sai: AND (10) va ORR (11) doi cho nhau
  wire [3:0] f_ = tb_top.dut.arm.ctrl.dec.Funct[4:1];
  wire [1:0] bug_alucontrol = !tb_top.dut.arm.ctrl.dec.ALUOp ? 2'b00 :
                              (f_ == 4'b0100) ? 2'b00 :   // ADD
                              (f_ == 4'b0010) ? 2'b01 :   // SUB
                              (f_ == 4'b0000) ? 2'b11 :   // AND -> ma cua ORR
                              (f_ == 4'b1100) ? 2'b10 : 2'bxx;   // ORR -> ma cua AND
  initial force tb_top.dut.arm.dp.u_alu.ALUControl = bug_alucontrol;
`endif
`ifdef BUG_2   // condcheck: EQ (Cond=0000) bo qua co Z, luon coi nhu Z=1
  wire bug_zero = (tb_top.dut.arm.ctrl.cl.cc.Cond == 4'b0000) ? 1'b1 : tb_top.dut.arm.ctrl.cl.cc.Flags[2];
  initial force tb_top.dut.arm.ctrl.cl.cc.zero = bug_zero;
`endif
`ifdef BUG_3   // decoder: MemW luon 0, STR khong ghi bo nho
  initial force tb_top.dut.arm.ctrl.dec.MemW = 1'b0;
`endif
`ifdef BUG_4   // regfile: ghi nham thanh ghi - Rd le (R1,R3..) bi ghi vao Rd-1 (mat bit 0), Rd van giu gia tri cu
  // Khong force wa3 (tren ModelSim wa3 cung net voi Instr[15:12] nen force se lam sai ca Instr).
  // Thay vao do: ngay sau canh len clk, sua truc tiep mang thanh ghi.
  reg [3:0]  w_;
  reg [31:0] old_, new_;
  reg        we_;
  always @(posedge tb_top.clk) begin   // doc truoc khi regfile cap nhat
    we_  = tb_top.dut.arm.RegWrite && !tb_top.reset;   // khong cai loi trong luc giu reset
    w_   = tb_top.dut.arm.Instr[15:12];
    new_ = tb_top.dut.arm.dp.Result;
    old_ = (w_ == 4'hF) ? 32'b0 : tb_top.dut.arm.dp.rf.rf[w_];
    #1 if (we_ && w_ != 4'hF && w_[0]) begin
      tb_top.dut.arm.dp.rf.rf[w_]            = old_;   // thanh ghi dung khong duoc ghi
      tb_top.dut.arm.dp.rf.rf[{w_[3:1],1'b0}] = new_;  // gia tri bi ghi nham vao Rd-1
    end
  end
`endif
`ifdef BUG_5   // datapath: PCNext luon la PC+4, lenh nhanh khong nhay
  initial force tb_top.dut.arm.dp.PCNext = tb_top.dut.arm.dp.PCPlus4;
`endif
endmodule
