`timescale 1ns/1ps
// dmem.sv - bo nho du lieu 64 word, viet giong imem cua thay (index a[31:2]).
// Dia chi >= 256 khong co o nho: doc ra X, ghi bi bo qua. Ref model bao FAIL cho truong hop nay.

module dmem
  (input  logic        clk, we,
   input  logic [31:0] a, wd,
   output logic [31:0] rd);

  logic [31:0] RAM[63:0];

  assign rd = RAM[a[31:2]];

  always_ff @(posedge clk)
    if (we) RAM[a[31:2]] <= wd;
endmodule
