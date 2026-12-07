import os
import subprocess

MUTATIONS = [
    (
        "FSM_NonOverlapping_Bug",
        "rtl/seq_detector_1011.sv",
        "next_state = S1;",
        "next_state = S0; // BUG: forgot overlap!"
    ),
    (
        "FSM_PartialOverlap_Bug",
        "rtl/seq_detector_1011.sv",
        "next_state = S2;",
        "next_state = S0; // BUG: broke S2 transition!"
    ),
    (
        "ALU_ZeroFlag_Stuck_Bug",
        "rtl/alu_4bit.v",
        "if (result == 4'b0000)",
        "if (result == 4'b0001) // BUG: wrong zero flag!"
    ),
    (
        "Counter_WrongStep_Bug",
        "rtl/counter_4bit.v",
        "4'd1",
        "4'd2 /* BUG: increments by 2 instead of 1! */"
    ),
]

TESTBENCHES = {
    "rtl/seq_detector_1011.sv": "tb/seq_detector_1011_tb.sv",
    "rtl/alu_4bit.v":           "tb/alu_4bit_tb.v",
    "rtl/counter_4bit.v":       "tb/counter_4bit_tb.v",
}

def run_bug_hunt():
    print("=== Starting Automated Bug Hunt (Mutation Testing) ===\n")
    caught = 0

    for bug_name, rtl_file, original_code, buggy_code in MUTATIONS:
        with open(rtl_file, "r") as f:
            clean_rtl = f.read()

        if original_code not in clean_rtl:
            print(f"[SKIP] {bug_name}: Could not match '{original_code}' in {rtl_file}")
            continue

        parts = clean_rtl.rsplit(original_code, 1)
        mutated_rtl = buggy_code.join(parts)

        temp_rtl = f"mutated_{os.path.basename(rtl_file)}"
        sim_out = f"{bug_name.lower()}.out"

        try:
            with open(temp_rtl, "w") as f:
                f.write(mutated_rtl)

            tb_file = TESTBENCHES[rtl_file]
            comp = subprocess.run(
                ["iverilog", "-g2012", "-o", sim_out, temp_rtl, tb_file],
                capture_output=True, text=True
            )
            if comp.returncode != 0:
                print(f"[COMPILE ERR] {bug_name}:\n{comp.stderr}")
                continue

            res = subprocess.run(["vvp", sim_out], capture_output=True, text=True)

            if "FAIL" in res.stdout or "ERROR" in res.stdout:
                print(f"[CAUGHT!] {bug_name} -> Testbench detected the bug!")
                caught += 1
            else:
                print(f"[ESCAPED!] {bug_name} -> WARNING: Testbench passed despite the bug!")
                print(res.stdout)
        finally:
            for tmp in (temp_rtl, sim_out):
                if os.path.exists(tmp):
                    os.remove(tmp)

    print(f"\n=== Bug Hunt Score: {caught}/{len(MUTATIONS)} Bugs Caught ===")

if __name__ == "__main__":
    run_bug_hunt()
