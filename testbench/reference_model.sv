// reference_model.sv - mo hinh tham chieu (ISS) viet theo dac ta lenh ARM
// chi doc file .hex, khong dung tin hieu nao ben trong DUT

module reference_model;

  logic [31:0] R[0:15];      // R15 khong dung, doc qua get_reg
  logic [31:0] pc;
  logic        N, Z, C, V;
  logic [31:0] imem[0:63];
  logic [31:0] mem[0:63];

  // ket qua ky vong cua lenh vua chay
  logic [31:0] e_pc, e_instr, e_wd3, e_adr, e_wdata, e_pcnext;
  logic        e_regwrite, e_memwrite;
  logic [3:0]  e_wa3;

  // thong tin cho coverage
  // kind: 0 ADD, 1 SUB, 2 AND, 3 ORR, 4 LDR, 5 STR, 6 B, 7 khac
  integer      e_kind;
  logic        e_s, e_condok;
  logic [3:0]  e_cond;
  logic [31:0] e_a, e_b;
  logic        e_v, e_c;

  // truy cap ngoai bo nho 64 word (dia chi byte >= 256): DUT khong co o nho nay -> scoreboard bao FAIL
  logic        e_oob_pc, e_oob_mem;

  integer i;

  function [31:0] get_reg(input [3:0] n);
    get_reg = (n == 4'd15) ? pc + 32'd8 : R[n];
  endfunction

  function logic cond_ok(input [3:0] cond);
    case (cond)
      4'h0: cond_ok = Z;
      4'h1: cond_ok = ~Z;
      4'h2: cond_ok = C;
      4'h3: cond_ok = ~C;
      4'h4: cond_ok = N;
      4'h5: cond_ok = ~N;
      4'h6: cond_ok = V;
      4'h7: cond_ok = ~V;
      4'h8: cond_ok = C & ~Z;
      4'h9: cond_ok = ~C | Z;
      4'hA: cond_ok = (N == V);
      4'hB: cond_ok = (N != V);
      4'hC: cond_ok = ~Z & (N == V);
      4'hD: cond_ok = Z | (N != V);
      default: cond_ok = 1'b1;
    endcase
  endfunction

  task clear_all();
    for (i = 0; i < 16; i = i + 1) R[i] = 0;
    for (i = 0; i < 64; i = i + 1) begin
      imem[i] = 0;
      mem[i]  = 0;
    end
  endtask

  task load(input string prog_file, input string data_file);
    $readmemh(prog_file, imem);
    $readmemh(data_file, mem);
  endtask

  // reset chi dua PC va co ve 0, thanh ghi va bo nho giu nguyen
  task reset_state();
    pc = 0;
    {N, Z, C, V} = 4'b0;
  endtask

  task step();
    logic [31:0] instr, a, b, res, addr, off;
    logic [32:0] sum;
    logic [3:0]  cmd, rn, rd;

    e_oob_pc  = (pc[31:8] != 0);
    e_oob_mem = 0;
    instr = e_oob_pc ? 32'bx : imem[pc[7:2]];   // imem cua DUT tra X khi ngoai 64 word
    rn    = instr[19:16];
    rd    = instr[15:12];

    e_pc       = pc;
    e_instr    = instr;
    e_regwrite = 0;
    e_memwrite = 0;
    e_wa3      = rd;
    e_wd3      = 0;
    e_adr      = 0;
    e_wdata    = 0;
    e_pcnext   = pc + 4;
    e_cond     = instr[31:28];
    e_condok   = cond_ok(instr[31:28]);
    e_s        = 0;
    e_kind     = 7;
    e_a        = 0;
    e_b        = 0;
    e_v        = 0;
    e_c        = 0;

    case (instr[27:26])
      2'b00: begin  // data processing
        cmd = instr[24:21];
        a   = get_reg(rn);
        b   = instr[25] ? {24'b0, instr[7:0]} : get_reg(instr[3:0]);
        e_a = a;
        e_b = b;
        e_s = instr[20];
        sum = 0;
        case (cmd)
          4'b0100: begin e_kind = 0; sum = {1'b0, a} + {1'b0, b};       res = sum[31:0]; end
          4'b0010: begin e_kind = 1; sum = {1'b0, a} + {1'b0, ~b} + 1;  res = sum[31:0]; end
          4'b0000: begin e_kind = 2; res = a & b; end
          4'b1100: begin e_kind = 3; res = a | b; end
          default: begin e_kind = 7; res = 0; end
        endcase
        if (e_kind == 0) e_v = (a[31] == b[31]) && (res[31] != a[31]);
        if (e_kind == 1) e_v = (a[31] != b[31]) && (res[31] != a[31]);
        e_c = sum[32];
        if (e_condok && e_kind != 7) begin
          e_regwrite = 1;
          e_wd3      = res;
          if (rd == 4'd15) e_pcnext = res;
          else             R[rd]    = res;
          if (e_s) begin
            N = res[31];
            Z = (res == 0);
            if (e_kind <= 1) begin
              C = e_c;
              V = e_v;
            end
          end
        end
      end
      2'b01: begin  // LDR / STR, offset duong
        addr  = get_reg(rn) + {20'b0, instr[11:0]};
        e_adr = addr;
        e_oob_mem = (addr[31:8] != 0);
        if (instr[20]) begin
          e_kind = 4;
          if (e_condok) begin
            e_regwrite = 1;
            e_wd3      = e_oob_mem ? 32'bx : mem[addr[7:2]];
            if (rd == 4'd15) e_pcnext = e_wd3;
            else             R[rd]    = e_wd3;
          end
        end else begin
          e_kind = 5;
          if (e_condok) begin
            e_memwrite       = 1;
            e_wdata          = get_reg(rd);
            if (!e_oob_mem) mem[addr[7:2]] = e_wdata;   // ngoai bo nho: DUT bo qua lenh ghi
          end
        end
      end
      2'b10: begin  // B
        e_kind = 6;
        off = {{6{instr[23]}}, instr[23:0], 2'b00};
        if (e_condok) e_pcnext = pc + 8 + off;
      end
      default: e_kind = 7;
    endcase

    pc = e_pcnext;
  endtask

endmodule
