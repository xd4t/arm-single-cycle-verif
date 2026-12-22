`timescale 1ns/1ps
// top.sv - noi arm (file cua thay) voi imem (cua thay) va dmem. Phan nay thay khong phat, viet theo sach.

module top
  (input  logic        clk, reset,
   output logic [31:0] WriteData, DataAdr,
   output logic        MemWrite);

  logic [31:0] PC, Instr, ReadData;

  arm  arm  (clk, reset, PC, Instr, MemWrite, DataAdr, WriteData, ReadData);
  imem imem (PC, Instr);
  dmem dmem (clk, MemWrite, DataAdr, WriteData, ReadData);
endmodule
