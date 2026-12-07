`timescale 1ns / 1ps

module seq_detector_1011_tb;
    logic clk;
    logic rst;
    logic in_bit;
    logic detected;

    logic [3:0] shift_reg;
    logic       exp_detected;
    int         errors = 0;

    // --- Functional Coverage Bins (Tracks how many times each corner case occurred) ---
    int cov_state_s0 = 0;
    int cov_state_s1 = 0;
    int cov_state_s2 = 0;
    int cov_state_s3 = 0;
    int cov_overlap_1011 = 0;   // Hit S3 -> S1 (detected = 1)
    int cov_overlap_1010 = 0;   // Hit S3 -> S2 (partial overlap recovery)
    int cov_reset_active = 0;   // Reset asserted while FSM was not idle

    seq_detector_1011 uut (
        .clk(clk),
        .rst(rst),
        .in_bit(in_bit),
        .detected(detected)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Sample Functional Coverage on every rising clock edge
    always @(posedge clk) begin
        case (uut.current_state)
            uut.S0: cov_state_s0++;
            uut.S1: cov_state_s1++;
            uut.S2: cov_state_s2++;
            uut.S3: begin
                cov_state_s3++;
                if (!rst && in_bit == 1'b1)  cov_overlap_1011++;
                if (!rst && in_bit == 1'b0)  cov_overlap_1010++;
            end
        endcase
        if (rst && uut.current_state != uut.S0)
            cov_reset_active++;
    end

    task send_bit(input logic b);
        begin
            @(negedge clk);
            in_bit = b;
            #1;

            exp_detected = (!rst) && ({shift_reg[2:0], b} == 4'b1011);

            assert (detected === exp_detected) else begin
                $display("FAIL at %0t | History=%b, in_bit=%b | Expected detected=%b, Got=%b",
                         $time, shift_reg[2:0], b, exp_detected, detected);
                errors++;
            end

            @(posedge clk);
            if (rst)
                shift_reg <= 4'b0000;
            else
                shift_reg <= {shift_reg[2:0], b};
        end
    endtask

    initial begin
        $timeformat(-9, 0, " ns", 6);

        // 1. Reset
        rst = 1; in_bit = 0; shift_reg = 4'b0000;
        repeat (2) @(posedge clk);
        @(negedge clk) rst = 0;

        // 2. Directed Overlap ("1011011")
        send_bit(1); send_bit(0); send_bit(1); send_bit(1);
        send_bit(0); send_bit(1); send_bit(1);

        // 3. Directed Partial Overlap ("101011")
        send_bit(1); send_bit(0); send_bit(1); // Enter S3 ("101")
        send_bit(0);                           // Partial overlap: S3 -> S2 ("10")
        send_bit(1); send_bit(1);              // Complete "1011" -> Match!


        // 4. Constrained Random Bitstream (200 cycles)
        for (int i = 0; i < 200; i++) begin
            send_bit($urandom % 2);
        end

        // 5. Mid-Stream Reset Check
        send_bit(1); send_bit(0); send_bit(1);
        @(negedge clk) rst = 1;
        send_bit(1);
        @(negedge clk) rst = 0;

        // --- Print Functional Coverage Summary ---
        $display("=== FUNCTIONAL COVERAGE REPORT ===");
        $display("COV_BIN: State_S0         = %0d", cov_state_s0);
        $display("COV_BIN: State_S1         = %0d", cov_state_s1);
        $display("COV_BIN: State_S2         = %0d", cov_state_s2);
        $display("COV_BIN: State_S3         = %0d", cov_state_s3);
        $display("COV_BIN: Overlap_1011     = %0d", cov_overlap_1011);
        $display("COV_BIN: Overlap_1010     = %0d", cov_overlap_1010);
        $display("COV_BIN: MidStream_Reset  = %0d", cov_reset_active);

        // Fail the test if ANY coverage bin has 0 hits (Coverage Hole!)
        if (cov_state_s0 == 0 || cov_state_s1 == 0 || cov_state_s2 == 0 ||
            cov_state_s3 == 0 || cov_overlap_1011 == 0 || cov_overlap_1010 == 0 ||
            cov_reset_active == 0) begin
            $display("FAIL: Functional Coverage Hole Detected (at least one bin hit 0 times)!");
            errors++;
        end

        $display("-----------------------------------------");
        if (errors == 0)
            $display("ALL FSM TESTS & 100%% COVERAGE PASSED! (0 errors)");
        else
            $display("FSM TESTBENCH FAILED with %0d error(s).", errors);

        $finish;
    end
endmodule
