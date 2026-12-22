# wave.do - cac tin hieu can xem tren waveform
add wave -noupdate /tb_top/clk
add wave -noupdate /tb_top/reset
add wave -noupdate -radix hex /tb_top/dut/arm/PC
add wave -noupdate -radix hex /tb_top/dut/arm/Instr
add wave -noupdate -divider controller
add wave -noupdate /tb_top/dut/arm/ctrl/dec/RegSrc
add wave -noupdate /tb_top/dut/arm/ctrl/dec/ImmSrc
add wave -noupdate /tb_top/dut/arm/ALUSrc
add wave -noupdate /tb_top/dut/arm/MemtoReg
add wave -noupdate /tb_top/dut/arm/RegWrite
add wave -noupdate /tb_top/dut/MemWrite
add wave -noupdate /tb_top/dut/arm/ALUControl
add wave -noupdate /tb_top/dut/arm/ctrl/dec/FlagW
add wave -noupdate /tb_top/dut/arm/ctrl/cl/Flags
add wave -noupdate /tb_top/dut/arm/PCSrc
add wave -noupdate -divider datapath
add wave -noupdate -radix hex /tb_top/dut/arm/dp/SrcA
add wave -noupdate -radix hex /tb_top/dut/arm/dp/SrcB
add wave -noupdate -radix hex /tb_top/dut/arm/ALUResult
add wave -noupdate /tb_top/dut/arm/ALUFlags
add wave -noupdate -radix unsigned /tb_top/dut/arm/dp/rf/wa3
add wave -noupdate -radix hex /tb_top/dut/arm/dp/Result
add wave -noupdate -radix hex /tb_top/dut/DataAdr
add wave -noupdate -radix hex /tb_top/dut/WriteData
add wave -noupdate -radix hex /tb_top/dut/ReadData
add wave -noupdate -radix hex /tb_top/dut/arm/dp/PCNext
add wave -noupdate -divider testbench
add wave -noupdate -radix unsigned /tb_top/cycle
add wave -noupdate -radix unsigned /tb_top/sb/errors
configure wave -namecolwidth 220
configure wave -timelineunits ns
update
wave zoom full
