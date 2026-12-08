import os
import subprocess
from datetime import datetime
from gen_vectors import generate_hex_file

STATIC_TESTS = [
    ("AND_Gate",     ["rtl/and_gate.v",          "tb/and_gate_tb.v"]),
    ("Full_Adder",   ["rtl/full_adder.v",        "tb/full_adder_tb.v"]),
    ("ALU_4bit",     ["rtl/alu_4bit.v",          "tb/alu_4bit_tb.v"]),
    ("Counter_4bit", ["rtl/counter_4bit.v",      "tb/counter_4bit_tb.v"]),
    ("FSM_Seq_1011", ["rtl/seq_detector_1011.sv","tb/seq_detector_1011_tb.sv"]),
    ("UART_TX",      ["rtl/uart_tx.sv",          "tb/uart_tx_tb.sv"]),
    ("CSR_Reg_File", ["rtl/reg_file.sv", "tb/reg_file_tb.sv"]),
    ("Sync_FIFO",    ["rtl/sync_fifo.sv",     "tb/tb_sync_fifo.sv"]),
    ("AMBA_APB_Slave", ["rtl/apb_slave.sv",   "tb/tb_apb_slave.sv"]),
]

CRV_SEEDS = [101, 202, 303, 404, 505, 606, 707, 808, 909, 1010]

def compile_and_run(test_label, files):
    sim_out = f"{test_label.lower()}.out"
    compile_cmd = ["iverilog", "-g2012", "-o", sim_out] + files
    comp_res = subprocess.run(compile_cmd, capture_output=True, text=True)

    if comp_res.returncode != 0:
        return False, f"[COMPILE ERROR] {test_label}\n{comp_res.stderr}"

    sim_res = subprocess.run(["vvp", sim_out], capture_output=True, text=True)
    log = sim_res.stdout

    if os.path.exists(sim_out):
        os.remove(sim_out)

    if "FAIL" in log or "ERROR" in log:
        return False, f"[FAIL] {test_label}\n{log}"
    return True, f"[PASS] {test_label}"

def main():
    report_lines = []
    timestamp = datetime.now().strftime("%Y-%m-%d %H:%M:%S")
    header = f"=== Design Validation Regression Report ({timestamp}) ===\n"
    print(header)
    report_lines.append(header)

    total_tests, passed_tests = 0, 0

    for name, files in STATIC_TESTS:
        total_tests += 1
        ok, msg = compile_and_run(name, files)
        print(msg)
        report_lines.append(msg)
        if ok:
            passed_tests += 1

    for seed in CRV_SEEDS:
        total_tests += 1
        test_label = f"ALU_CRV_seed_{seed}"
        generate_hex_file(filename="alu_vectors.hex", seed=seed)

        ok, msg = compile_and_run(test_label, ["rtl/alu_4bit.v", "tb/alu_crv_tb.sv"])
        print(msg)
        report_lines.append(msg)
        if ok:
            passed_tests += 1

    if os.path.exists("alu_vectors.hex"):
        os.remove("alu_vectors.hex")

    summary = f"\n=== Summary: {passed_tests}/{total_tests} Tests Passed ==="
    print(summary)
    report_lines.append(summary + "\n")

    with open("regression_report.txt", "w") as f:
        f.write("\n".join(report_lines))

    print("Saved detailed log to regression_report.txt")

if __name__ == "__main__":
    main()
