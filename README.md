# SystemVerilog & Python Post-Silicon & Design Validation Portfolio

An end-to-end hardware verification and silicon bring-up automation suite built with **SystemVerilog**, **Icarus Verilog (`-g2012`)**, **GTKWave**, and **Python**. Demonstrates both **Post-Silicon Validation** workflows (memory-mapped CSR bring-up, Walking-1s bit-bashing, Voltage vs. Frequency Shmoo sweeps) and **Pre-Silicon Design Verification (DV)** methodologies (Constrained Random Verification, passive protocol monitors, functional coverage closure, and RTL mutation testing).

## Key Post-Silicon & Design Validation Highlights

1. **Post-Silicon Voltage vs. Frequency Shmoo Sweep (`scripts/shmoo_sweep.py`, `tb/shmoo_dut_tb.sv`)**
   - Automates a 64-corner **PVT (Process, Voltage, Temperature)** sweep across supply voltages (`0.70 V`–`1.05 V`) and clock frequencies (`100 MHz`–`450 MHz`) at `85°C` against a mini-SoC RTL subsystem (`reg_file` + `alu_4bit`).
   - Polls hardware error flags via memory-mapped CSR reads (`$value$plusargs`), renders a visual ASCII Shmoo matrix in the terminal, and exports characterization results to `shmoo_results.csv`.
2. **Memory-Mapped CSR Register File & Bring-Up Suite (`rtl/reg_file.sv`, `tb/reg_file_tb.sv`)**
   - Implements a 32-bit byte-addressed Control & Status Register block supporting **`RW`** (`CTRL_REG`), **`RO`** (`CHIP_ID_REG`, live `STATUS_REG`), and **`W1C`** (Write-1-to-Clear `ERR_FLAG_REG`) access policies plus unmapped address decode (`0xDEADBEEF`).
   - Executes Post-Silicon bring-up diagnostics including reset-default checks, 32-bit **Walking-1s / Walking-0s** bit-bashing, read-only write-protection checks, and `W1C` interrupt-clearing verification.
3. **UART Transmitter Protocol Verification (`rtl/uart_tx.sv`, `tb/uart_tx_tb.sv`)**
   - Parameterized baud-rate division (`CLKS_PER_BIT`) with `IDLE`, `START`, `DATA` (LSB-first), and `STOP` framing states.
   - Passive serial receiver monitor that samples mid-bit windows, verifies framing bits, checks `tx_busy` handshaking, and validates immunity to mid-frame `tx_start` glitches.
4. **Overlapping `1011` Sequence Detector & Functional Coverage (`rtl/seq_detector_1011.sv`, `tb/seq_detector_1011_tb.sv`)**
   - Verifies back-to-back overlapping matches (`1011011`), partial overlap recovery (`101011`), and mid-stream synchronous resets against a golden shift register.
   - Tracks 7 functional coverage bins and fails automatically if any coverage hole occurs.
5. **Python + SystemVerilog Constrained Random Verification & Mutation Testing (`scripts/`)**
   - **`gen_vectors.py` & `run_regression.py`:** Generates weighted-random stimulus (`$readmemh`), runs 10 reproducible seeds (2,000+ vectors) alongside all directed suites (`17/17` tests), and exports timestamped audit reports.
   - **`bug_hunt.py`:** Programmatically injects synthetic RTL defects into temporary design copies to prove **100% bug-detection effectiveness (`4/4` bugs caught)**.

## Repository Structure

```text
verilog-dv-portfolio/
├── rtl/                        # Synthesizable SystemVerilog & Verilog Hardware Blocks
│   ├── reg_file.sv             # 32-bit Memory-Mapped CSR Block (RW, RO, W1C)
│   ├── uart_tx.sv              # Parameterized UART Transmitter
│   ├── seq_detector_1011.sv    # Overlapping 1011 Mealy FSM
│   ├── alu_4bit.v              # 4-Bit Arithmetic Logic Unit
│   ├── counter_4bit.v          # 4-Bit Synchronous Up-Counter
│   ├── full_adder.v            # 1-Bit Full Adder
│   └── and_gate.v              # 2-Input AND Gate
├── tb/                         # Self-Checking Testbenches, Monitors & Scoreboards
│   ├── reg_file_tb.sv          # Walking-1s/0s & RW/RO/W1C Access Policy Bring-Up TB
│   ├── shmoo_dut_tb.sv         # Timing-Aware Mini-SoC Wrapper for Shmoo Sweeps
│   ├── uart_tx_tb.sv           # Passive UART Receiver Monitor & Protocol Scoreboard
│   ├── seq_detector_1011_tb.sv # Golden Shift-Register Checker & Functional Coverage
│   ├── alu_crv_tb.sv           # \$readmemh Constrained-Random Scoreboard
│   └── ...                     # Directed & Self-Checking Unit Testbenches
└── scripts/                    # Python Validation & Regression Automation
    ├── shmoo_sweep.py          # Voltage vs. Frequency Shmoo Plot & CSV Generator
    ├── run_regression.py       # Multi-Seed Automated Regression Runner
    ├── gen_vectors.py          # Weighted Constrained-Random Stimulus Generator
    └── bug_hunt.py             # Automated RTL Mutation Testing Framework
```

## Quick Start

### Prerequisites
- [Icarus Verilog](https://bleyer.org) (`iverilog` and `vvp` in system `PATH`)
- Python 3.10+ (uses Python standard library only—no external packages required)

### 1. Run Post-Silicon Voltage vs. Frequency Shmoo Sweep
```bash
python scripts/shmoo_sweep.py
```

### 2. Run Full Multi-Seed Regression Suite (17 Test Suites)
```bash
python scripts/run_regression.py
```

### 3. Run Automated RTL Bug Hunt (Mutation Testing)
```bash
python scripts/bug_hunt.py
```
