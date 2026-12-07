`timescale 1ns / 1ps

module full_adder_tb;
    reg  a, b, cin;
    wire sum, cout;

    reg [1:0] expected;   // Holds the 2-bit expected {cout, sum}
    integer i;
    integer errors = 0;   // Tracks total failed test cases

    full_adder uut (
        .a(a),
        .b(b),
        .cin(cin),
        .sum(sum),
        .cout(cout)
    );

    initial begin
        // Format %t to display cleanly in nanoseconds instead of picoseconds
        $timeformat(-9, 0, " ns", 6);

        for (i = 0; i < 8; i = i + 1) begin
            {a, b, cin} = i[2:0];
            #10; // Wait 10 ns for outputs to settle

            // Calculate the expected 2-bit sum
            expected = a + b + cin;

            // Compare actual hardware output against expected value
            if ({cout, sum} !== expected) begin
                $display("FAIL at %0t | Inputs: a=%b b=%b cin=%b | Expected: %b, Got: %b",
                         $time, a, b, cin, expected, {cout, sum});
                errors = errors + 1;
            end else begin
                $display("PASS at %0t | a=%b b=%b cin=%b -> cout=%b sum=%b",
                         $time, a, b, cin, cout, sum);
            end
        end

        // Final Test Summary
        $display("-----------------------------------------");
        if (errors == 0)
            $display("ALL TESTS PASSED! (0 errors)");
        else
            $display("TESTBENCH FAILED with %0d error(s).", errors);

        $finish;
    end
endmodule
