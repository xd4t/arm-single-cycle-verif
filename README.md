# ARM single-cycle processor: SystemVerilog verification

A self-checking SystemVerilog testbench for a single-cycle ARM processor. The testbench runs assembly test programs on the DUT and compares it, cycle by cycle, against an independent reference model. It reports functional coverage and was checked against five injected design bugs.

The simulations were run in ModelSim - Intel FPGA Starter Edition 2020.1 (`testbench/results/modelsim_version.txt`). The logs in `testbench/results/` are the output of those runs. I could not re-run them when preparing this repository.

## Design under test and attribution

The DUT is a single-cycle ARM processor that implements `ADD`, `SUB`, `AND`, `ORR`, `LDR`, `STR`, `B` and conditional execution (including `BEQ`). It follows the single-cycle ARM design in *Digital Design and Computer Architecture: ARM Edition* by Sarah L. Harris and David Money Harris (Chapter 7). The header of `project/single_cycle_arm_ch7.sv` states this and describes the file as a re-implementation of that architecture, not a verbatim copy of the textbook HDL.

| File | Origin |
|---|---|
| `project/single_cycle_arm_ch7.sv` | Processor core (controller + datapath). Provided as course material, based on Harris & Harris. Not written by the repo owner. |
| `project/imem.sv` | Instruction memory. Provided as course material. |
| `project/top.sv`, `project/dmem.sv` | Written by the repo owner, following the textbook. |
| `testbench/`, `run.do`, `docs/test_plan.md` | Written by the repo owner (reference model, scoreboard, coverage, bug injection, test programs, tooling). |

The course-provided files and the textbook design belong to their respective authors. This repository does not add a license to them, and no license applies to the repository as a whole. The verification code is shared for portfolio purposes.

## Testbench architecture

```
                 testbench/tests/*.hex  (assembled by tools/asm.py from *.s)
                    |                              |
                    v                              v
              +-----------+                +-----------------+
              |  driver   |--- program --->|  DUT (top)      |
              +-----------+   + dmem init  |  arm + imem+dmem|
                    |                      +--------+--------+
                    | same program                  | PC, Instr, RegWrite, wa3, wd3,
                    v                               | MemWrite, adr, wdata, PCNext, flags
           +------------------+              +------v------+
           | reference_model  |-- expected ->|   monitor   |
           | (ISS, reads only |   values     +------+------+
           |  the .hex files) |                     |
           +------------------+              +------v------+     +------------+
                    |                        | scoreboard  |<----|  coverage  |
                    +----- expected -------->| (checks,    |     | (28 items) |
                                             |  [FAIL] log)|     +------------+
                                             +-------------+
        bug_inject.sv: forces one wrong signal in the DUT when compiled with +define+BUG_n
```

- **driver** loads the same program and data memory image into the DUT and the reference model.
- **reference_model** is an instruction-set model written from the ARM instruction spec. It only reads the `.hex` files and uses no DUT signals.
- **monitor / scoreboard** sample the DUT on every clock cycle (negedge). They compare `pc`, `instr`, `regwrite`, `memwrite`, `pc_next`, the NZCV flags, `wa3`/`wd3` on register writes, and `adr`/`wdata` on memory writes. At the end of each test they compare R0-R14 and all 64 data-memory words with the reference model. They also compare against `EXPECT` values computed by hand in the `.s` file.
- **coverage** counts 28 items (instructions, branch directions, ALU operand corner cases, memory patterns, reset).
- **bug_inject** forces one deliberate fault into the DUT through `force` (or, for `BUG_4`, a direct write to the register array). It does not modify the RTL.

## Repository layout

```
project/                    DUT: single_cycle_arm_ch7.sv, imem.sv, top.sv, dmem.sv
testbench/
  tb_top.sv                 top-level testbench, runs the 8 tests in sequence
  driver.sv  monitor.sv  reference_model.sv  scoreboard.sv  coverage.sv
  bug_inject.sv             fault injection (BUG_1 .. BUG_5)
  tests/                    t00..t07: .s source, .hex (imem), _dmem.hex, _exp.txt
  tools/asm.py              small ARM assembler (.s -> .hex)
  wave.do                   ModelSim waveform setup
  results/                  logs, coverage summaries, waveform screenshots
  README_RUN.txt            extra run notes
docs/test_plan.md           test plan (test cases TC01-TC32, coverage mapping)
run.do                      ModelSim script
memfile.dat                 default image read by imem.sv (overwritten by the driver at run time)
```

Note: comments, log text and `docs/test_plan.md` are written in Vietnamese (without diacritics in code and logs).

## How to run (ModelSim)

From the repository root (the folder containing `run.do`), with `vlog`/`vsim` on the `PATH`:

```
vsim -c -do run.do              # console run, writes testbench/results/
vsim -do "do run.do gui"        # GUI run, loads testbench/wave.do
vsim -c -do "do run.do BUG_2"   # run with an injected bug (BUG_1 .. BUG_5)
```

A passing run ends with `ALL TESTS PASSED`. Python 3 is only needed to re-assemble the `.s` files:
`python testbench/tools/asm.py --all testbench/tests`.

## Tests

| Test | What it exercises |
|---|---|
| `t00_book` | Example program from the textbook, `R15` reads (PC+8), writes to `R15`, conditional instructions |
| `t01_add_sub` | `ADD`/`SUB` corner cases: zero operands, equal operands, negative results, overflow (V), carry (C) |
| `t02_logic` | `AND`/`ORR`: alternating bit patterns, all-ones, all-zeros, single-bit operands, immediates |
| `t03_load` | `LDR` from several addresses, base + offset, use of a just-loaded value |
| `t04_store` | `STR` to several addresses, overwrite and read back, store of zero |
| `t05_branch` | `BEQ` taken / not taken, forward and backward branches, `B` loop |
| `t06_integration` | All instruction types in one program, plus an array-sum loop |
| `t07_reset_rerun` | Reset at start-up and mid-run, then re-run and compare the final state |

`docs/test_plan.md` lists the individual test cases (TC01-TC32) and maps them to the coverage items.

## Results

From `testbench/results/simulation.log`:

| Test | Checks | Errors |
|---|---|---|
| t00_book | 273 | 0 |
| t01_add_sub | 290 | 0 |
| t02_logic | 349 | 0 |
| t03_load | 196 | 0 |
| t04_store | 257 | 0 |
| t05_branch | 414 | 0 |
| t06_integration | 506 | 0 |
| t07_reset_rerun | 376 | 0 |
| **Total** | **2661** | **0** |

Functional coverage (`testbench/results/coverage_summary.txt`): **28 / 28 items covered**. This is functional coverage of the items defined in `coverage.sv`. It is not code coverage (line/branch/toggle), which was not measured.

### Bug injection

Each bug was compiled in with `+define+BUG_n` and the full suite was run (`testbench/results/bug_injection.log`, per-bug logs `BUG_n_simulation.log`):

| Bug | Injected fault | Tests that failed | Total errors |
|---|---|---|---|
| `BUG_1` | `AND` and `ORR` ALU codes swapped | t00, t02, t06, t07 | 77 |
| `BUG_2` | `BEQ` ignores the Z flag | t00, t05, t06 | 50 |
| `BUG_3` | `STR` never asserts MemWrite | t00, t01, t02, t04, t06, t07 | 113 |
| `BUG_4` | Odd-numbered `Rd` written into `Rd-1` instead | all 8 | 275 |
| `BUG_5` | Branches never taken (PCNext always PC+4) | all 8 | 110 |

All 5 injected bugs were detected. The failing tests match the table of expected detections recorded in `bug_injection.log`. Some `BUG_4` failures show `x` values: a wrong register write corrupts a base address, so a later `LDR` reads outside the 64-word `dmem`. The log explains this.

## Waveforms

ModelSim waveforms of the passing run are in `testbench/results/waveforms/`: `add_sub`, `and_orr`, `ldr`, `str`, `beq_taken`, `beq_not_taken`, `reset`.

Taken `BEQ` (`PCSrc` = 1, PC jumps):

![BEQ taken](testbench/results/waveforms/beq_taken.png)

Store instructions (`MemWrite` pulses, addresses and data on `DataAdr`/`WriteData`):

![STR](testbench/results/waveforms/str.png)

`bug2_beq.png` and `bug5_beq.png` show the same branch region with `BUG_2` and `BUG_5` injected.

## Known limitations

- Only the instruction subset above is implemented and verified; there is no shifter, no byte access and no multiply.
- Data memory is 64 words. Addresses at or above 256 read as `X` and ignore writes. The reference model reports a FAIL for such accesses.
- Results come from one simulator version (ModelSim Starter Edition 2020.1). The code has not been run on other simulators.
