// monitor.sv - lay mau tin hieu DUT o canh xuong va ghi log

module monitor
  (input logic        clk,
   input logic [31:0] pc, instr,
   input logic        regwrite,
   input logic [3:0]  wa3,
   input logic [31:0] wd3,
   input logic        memwrite,
   input logic [31:0] adr, wdata,
   input logic [31:0] pc_next);

  logic [31:0] m_pc, m_instr, m_wd3, m_adr, m_wdata, m_pcnext;
  logic        m_regwrite, m_memwrite;
  logic [3:0]  m_wa3;

  task sample(input integer fd, input integer cycle);
    m_pc       = pc;
    m_instr    = instr;
    m_regwrite = regwrite;
    m_wa3      = wa3;
    m_wd3      = wd3;
    m_memwrite = memwrite;
    m_adr      = adr;
    m_wdata    = wdata;
    m_pcnext   = pc_next;
    $fdisplay(fd, "%7t %5d  %08h  %08h   %b   %2d  %08h   %b   %08h  %08h  %08h",
              $time, cycle, m_pc, m_instr, m_regwrite, m_wa3, m_wd3,
              m_memwrite, m_adr, m_wdata, m_pcnext);
  endtask

  task header(input integer fd);
    $fdisplay(fd, "   time cycle  pc        instr      rw  wa3  wd3        mw  adr       wdata     pc_next");
  endtask

endmodule
