`timescale 1ns / 1ps

module and_gate_tb;
    reg a, b;
    wire y;

    // Connect the design module
    and_gate uut (
        .a(a),
        .b(b),
        .y(y)
    );

    initial begin
        // Create a waveform file for viewing signals
        $dumpfile("wave.vcd");
        $dumpvars(0, and_gate_tb);

        // Apply test inputs every 10 nanoseconds
        a = 0; b = 0; #10;
        a = 0; b = 1; #10;
        a = 1; b = 0; #10;
        a = 1; b = 1; #10;

        $finish;
    end
endmodule
