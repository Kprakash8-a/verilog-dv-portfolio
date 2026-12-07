# SystemVerilog & Python Design Validation (DV) Portfolio

A self-checking hardware verification suite built with **SystemVerilog**, **Icarus Verilog (`-g2012`)**, **GTKWave**, and **Python**. Demonstrates industry-standard Design Validation methodologies including Constrained Random Verification (CRV), protocol monitors, functional coverage closure, mutation testing, and multi-seed regression automation.

## Repository Structure

- **`rtl/`** — Synthesizable Verilog/SystemVerilog hardware blocks (`uart_tx`, overlapping `1011` Mealy FSM, 4-bit ALU, 4-bit synchronous counter, full adder).
- **`tb/`** — Self-checking testbenches featuring golden reference models, SystemVerilog immediate assertions (`assert`), passive protocol monitors, and functional coverage bins.
- **`scripts/`** — Python automation framework for multi-seed regression execution, constrained-random stimulus generation (`$readmemh`), and RTL mutation testing.

## Key Verification Highlights

1. **UART Transmitter Protocol Verification (`rtl/uart_tx.sv`, `tb/uart_tx_tb.sv`)**
   - Parameterized baud-rate division (`CLKS_PER_BIT`) with `IDLE`, `START`, `DATA` (LSB-first), and `STOP` states.
   - Passive serial receiver monitor that samples mid-bit windows, verifies framing bits, checks `tx_busy` handshaking, and validates immunity to mid-frame `tx_start` glitches.
2. **Overlapping `1011` Sequence Detector & Functional Coverage (`rtl/seq_detector_1011.sv`, `tb/seq_detector_1011_tb.sv`)**
   - Verifies back-to-back overlapping matches (`1011011`), partial overlap recovery (`101011`), and mid-stream synchronous resets against a golden shift register.
   - Tracks 7 functional coverage bins (all states, full overlap, partial overlap, active reset) and fails automatically if any coverage hole occurs.
3. **Python + SystemVerilog Constrained Random Verification (`scripts/gen_vectors.py`, `tb/alu_crv_tb.sv`)**
   - Generates seed-reproducible, weighted-random stimulus and golden reference vectors in Python, loaded into SystemVerilog via `$readmemh`.
   - Executes 10 distinct random seeds (2,000 total vectors) per regression run.
4. **Automated Mutation Testing (`scripts/bug_hunt.py`)**
   - Programmatically injects RTL defects (missing FSM overlap transitions, stuck flags, counter step errors) into temporary copies to verify 100% bug-detection effectiveness (`4/4` bugs caught).

## Quick Start

### Prerequisites
- [Icarus Verilog](https://bleyer.org) (`iverilog` and `vvp` in system `PATH`)
- Python 3.10+ (uses standard library only—no external dependencies required)

### Run Multi-Seed Regression (16 Test Suites)
```bash
python scripts/run_regression.py
```

### Run Automated Bug Hunt (Mutation Testing)
```bash
python scripts/bug_hunt.py
```
