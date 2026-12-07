`timescale 1ns / 1ps

module alu_4bit_tb;
    reg  [3:0] a, b;
    reg  [1:0] op;
    wire [3:0] result;
    wire       zero;

    // Golden reference variables (expected outputs)
    reg  [3:0] exp_result;
    reg        exp_zero;

    integer i;
    integer errors = 0;

    // Instantiate the Design Under Test (DUT)
    alu_4bit uut (
        .a(a),
        .b(b),
        .op(op),
        .result(result),
        .zero(zero)
    );

    // Reusable Task: Applies inputs, waits, calculates golden model, and checks outputs
    task check_alu;
        input [3:0] in_a;
        input [3:0] in_b;
        input [1:0] in_op;
        begin
            a  = in_a;
            b  = in_b;
            op = in_op;
            #10; // Wait for combinational logic to settle

            // 1. Golden Reference Model (independent behavioral calculation)
            case (in_op)
                2'b00: exp_result = in_a + in_b;
                2'b01: exp_result = in_a - in_b;
                2'b10: exp_result = in_a & in_b;
                2'b11: exp_result = in_a | in_b;
            endcase
            exp_zero = (exp_result == 4'b0000) ? 1'b1 : 1'b0;

            // 2. Self-Check Comparison
            if (result !== exp_result || zero !== exp_zero) begin
                $display("FAIL at %0t | op=%b a=%d b=%d | Expected: res=%d zero=%b | Got: res=%d zero=%b",
                         $time, op, a, b, exp_result, exp_zero, result, zero);
                errors = errors + 1;
            end
        end
    endtask

    initial begin
        $timeformat(-9, 0, " ns", 6);

        // --- Step A: Directed Corner Cases (Always test boundaries first!) ---
        check_alu(4'd0,  4'd0,  2'b00); // 0 + 0 (tests zero flag on addition)
        check_alu(4'd15, 4'd15, 2'b00); // 15 + 15 (tests 4-bit overflow wrap-around)
        check_alu(4'd5,  4'd5,  2'b01); // 5 - 5 (tests zero flag on subtraction)
        check_alu(4'd3,  4'd7,  2'b01); // 3 - 7 (tests underflow wrap-around)

        // --- Step B: 100 Randomized Test Vectors ---
        for (i = 0; i < 100; i = i + 1) begin
            // $urandom generates a 32-bit unsigned random number; Verilog truncates to bit width
            check_alu($urandom, $urandom, $urandom);
        end

        // --- Final Summary ---
        $display("-----------------------------------------");
        if (errors == 0)
            $display("ALL 104 ALU TESTS PASSED! (0 errors)");
        else
            $display("ALU TESTBENCH FAILED with %0d error(s).", errors);

        $finish;
    end
endmodule
