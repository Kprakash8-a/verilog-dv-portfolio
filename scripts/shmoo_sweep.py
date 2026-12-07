import csv
import os
import subprocess

# Post-Silicon Characterization Sweep Axes
VOLTAGES_V   = [1.05, 1.00, 0.95, 0.90, 0.85, 0.80, 0.75, 0.70]  # High -> Low Voltage
FREQS_MHZ    = [100, 150, 200, 250, 300, 350, 400, 450]          # Low -> High Frequency
TEMP_C       = 85                                                # Worst-case Hot Corner (85°C)

def is_timing_violated(voltage_v, freq_mhz, temp_c=TEMP_C):
    """
    CMOS Critical-Path Delay Model:
    Lower voltage & higher temperature increase propagation delay (ns).
    If delay exceeds clock period (1000 / freq_mhz ns), setup timing fails.
    """
    clock_period_ns = 1000.0 / freq_mhz
    temp_derating   = 1.0 + 0.002 * (temp_c - 25)  # +0.2% delay per °C above 25°C
    critical_delay_ns = (2.15 / (voltage_v ** 1.35)) * temp_derating
    return critical_delay_ns > clock_period_ns

def run_shmoo_sweep():
    sim_out = "shmoo_sim.out"
    compile_cmd = [
        "iverilog", "-g2012", "-o", sim_out,
        "rtl/reg_file.sv", "rtl/alu_4bit.v", "tb/shmoo_dut_tb.sv"
    ]
    subprocess.run(compile_cmd, check=True)

    grid = []
    pass_count = 0
    total_points = len(VOLTAGES_V) * len(FREQS_MHZ)

    print(f"=== Post-Silicon Voltage vs. Frequency Shmoo Sweep (Temp = {TEMP_C}°C) ===\n")

    try:
        for v in VOLTAGES_V:
            row_results = []
            for f in FREQS_MHZ:
                violated = 1 if is_timing_violated(v, f) else 0
                res = subprocess.run(
                    ["vvp", sim_out, f"+SETUP_VIOLATION={violated}"],
                    capture_output=True, text=True
                )
                passed = "SHMOO_POINT: PASS" in res.stdout
                if passed:
                    pass_count += 1
                row_results.append("P" if passed else "F")
            grid.append((v, row_results))
    finally:
        if os.path.exists(sim_out):
            os.remove(sim_out)

    # --- 1. Render Visual ASCII Shmoo Plot ---
    header = "Vdd \\ Freq | " + " ".join(f"{f:>4d}" for f in FREQS_MHZ) + " (MHz)"
    print(header)
    print("-" * len(header))
    for v, row in grid:
        cells = " ".join(f"  {cell} " for cell in row)
        print(f"   {v:0.2f} V  | {cells}")

    print(f"\nLegend: [P] = Pass (CSR ERR_FLAG=0) | [F] = Setup Timing Fail (CSR ERR_FLAG=1)")
    print(f"Passing Operating Window: {pass_count}/{total_points} corners ({(pass_count/total_points)*100:.1f}%)\n")

    # --- 2. Export CSV Report for Lab Analysis ---
    csv_file = "shmoo_results.csv"
    with open(csv_file, "w", newline="") as f:
        writer = csv.writer(f)
        writer.writerow(["Voltage_V \\ Freq_MHz"] + [f"{f}MHz" for f in FREQS_MHZ])
        for v, row in grid:
            writer.writerow([f"{v:.2f}V"] + row)

    print(f"Exported Shmoo characterization matrix to {csv_file}")

if __name__ == "__main__":
    run_shmoo_sweep()
