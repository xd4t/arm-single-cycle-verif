# run.do - chay toan bo testbench ARM single-cycle
# Chay o thu muc goc (chua project/, testbench/, run.do):
#   vsim -c -do run.do            chay console, ket qua trong testbench/results/
#   vsim -do "do run.do gui"      mo GUI, nap wave.do
#   vsim -c -do "do run.do BUG_1" chay voi loi gia lap (BUG_1 .. BUG_5),
#                                 log ghi vao testbench/results/BUG_1_simulation.log
# Can python 3 neu muon dich lai file .s (testbench/tools/asm.py), file .hex da co san.

set mode "batch"
set bug  ""
if {$argc >= 1} {
  if {$1 == "gui"} { set mode "gui" } else { set bug $1 }
}

if {[file exists work]} { vdel -lib work -all }
vlib work

if {$bug == ""} {
  vlog -sv -timescale 1ns/1ps project/*.sv testbench/*.sv
} else {
  vlog -sv -timescale 1ns/1ps +define+$bug project/*.sv testbench/*.sv
}

if {$mode == "gui"} {
  vsim -onfinish stop -voptargs=+acc work.tb_top
  do testbench/wave.do
  run -all
} else {
  if {$bug == ""} {
    vsim -c -voptargs=+acc work.tb_top
  } else {
    vsim -c -voptargs=+acc work.tb_top +RESDIR=testbench/results/${bug}_
  }
  run -all
  quit -f
}
