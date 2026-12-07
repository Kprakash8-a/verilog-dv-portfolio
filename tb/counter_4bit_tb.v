`timescale 1ns / 1ps

module counter_4bit_tb;
    reg        clk;
    reg        rst;
    reg        enable;
    wire [3:0] count;

    reg  [3:0] exp_count;
    integer i;
    integer errors = 0;

    counter_4bit uut (
        .clk(clk),
        .rst(rst),
        .enable(enable),
        .count(count)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        $dumpfile("counter_wave.vcd");
        $dumpvars(0, counter_4bit_tb);

        // 1. Reset check
        rst = 1; enable = 0; exp_count = 0;
        @(posedge clk); #1;
        if (count !== exp_count) begin
            $display("FAIL [Reset] Expected: %d, Got: %d", exp_count, count);
            errors = errors + 1;
        end

        // 2. Count 18 cycles (checks step-by-step counting + 15 -> 0 wrap-around)
        @(negedge clk);
        rst = 0;
        enable = 1;

        for (i = 0; i < 18; i = i + 1) begin
            @(posedge clk); #1;
            exp_count = exp_count + 4'd1;
            if (count !== exp_count) begin
                $display("FAIL [Count] Cycle %0d | Expected: %d, Got: %d", i, exp_count, count);
                errors = errors + 1;
            end
        end

        // 3. Summary
        if (errors == 0)
            $display("ALL COUNTER TESTS PASSED! (0 errors)");
        else
            $display("COUNTER TESTBENCH FAILED with %0d error(s).", errors);

        $finish;
    end
endmodule
