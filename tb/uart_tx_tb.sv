`timescale 1ns / 1ps

module uart_tx_tb;
    localparam int CLKS_PER_BIT = 8;

    logic       clk;
    logic       rst;
    logic       tx_start;
    logic [7:0] tx_data;
    logic       tx_serial;
    logic       tx_busy;

    logic [7:0] expected_byte;
    int         rx_count = 0;
    int         errors   = 0;

    // Instantiate DUT
    uart_tx #(.CLKS_PER_BIT(CLKS_PER_BIT)) uut (
        .clk(clk),
        .rst(rst),
        .tx_start(tx_start),
        .tx_data(tx_data),
        .tx_serial(tx_serial),
        .tx_busy(tx_busy)
    );

    // 100 MHz Clock (10 ns period)
    initial clk = 0;
    always #5 clk = ~clk;

    // --- PASSIVE UART RECEIVER MONITOR & SCOREBOARD ---
    // Runs continuously in parallel, listening only to 'tx_serial'
    initial begin
        logic [7:0] sampled_byte;
        @(negedge rst); // Wait for reset release

        forever begin
            // 1. Wait for Start Bit (falling edge on tx_serial)
            @(negedge tx_serial);

            // 2. Advance half a bit period to sample dead-center of the Start Bit
            repeat (CLKS_PER_BIT / 2) @(posedge clk);
            assert (tx_serial === 1'b0) else begin
                $display("FAIL [Start Bit] Glitch detected on tx_serial at %0t!", $time);
                errors++;
            end

            // 3. Sample all 8 Data Bits at the exact center of each bit window
            for (int b = 0; b < 8; b++) begin
                repeat (CLKS_PER_BIT) @(posedge clk);
                sampled_byte[b] = tx_serial;
            end

            // 4. Sample center of Stop Bit (must be 1'b1)
            repeat (CLKS_PER_BIT) @(posedge clk);
            assert (tx_serial === 1'b1) else begin
                $display("FAIL [Stop Bit] Expected 1, got %b at %0t!", tx_serial, $time);
                errors++;
            end

            // 5. Scoreboard Comparison
            rx_count++;
            if (sampled_byte !== expected_byte) begin
                $display("FAIL [Byte %0d] Expected 0x%02h (%b), Monitor received 0x%02h (%b)",
                         rx_count, expected_byte, expected_byte, sampled_byte, sampled_byte);
                errors++;
            end else begin
                $display("PASS [Byte %0d] Verified UART frame 0x%02h (%b)",
                         rx_count, sampled_byte, sampled_byte);
            end
        end
    end

    // --- DRIVER TASK ---
    task send_uart_byte(input logic [7:0] data);
        begin
            // Wait until transmitter is idle
            while (tx_busy) @(posedge clk);

            @(negedge clk);
            expected_byte = data;
            tx_data       = data;
            tx_start      = 1'b1;

            @(negedge clk);
            tx_start      = 1'b0;

            // Verify tx_busy asserts during transmission
            assert (tx_busy === 1'b1) else begin
                $display("FAIL [Busy Flag] tx_busy did not assert for byte 0x%02h!", data);
                errors++;
            end
        end
    endtask

    // --- TEST SEQUENCE ---
    initial begin
        $dumpfile("uart_wave.vcd");
        $dumpvars(0, uart_tx_tb);
        $timeformat(-9, 0, " ns", 6);

        rst = 1; tx_start = 0; tx_data = 8'h00;
        repeat (3) @(posedge clk);
        @(negedge clk) rst = 0;

        // 1. Corner Cases: All zeros, all ones, alternating bits
        send_uart_byte(8'h00);
        send_uart_byte(8'hFF);
        send_uart_byte(8'hA5); // 1010_0101

        // 2. Protocol Corner Case: Mid-frame tx_start glitch!
        // Try pulsing tx_start with bogus data (8'hEE) while 8'h5A is already transmitting.
        // The DUT MUST ignore 8'hEE and finish sending 8'h5A cleanly!
        send_uart_byte(8'h5A);
        repeat (15) @(posedge clk); // Wait until mid-frame
        @(negedge clk);
        tx_data  = 8'hEE; // Bogus overwrite attempt
        tx_start = 1'b1;
        @(negedge clk);
        tx_start = 1'b0;

        // 3. 10 Randomized UART Bytes
        for (int i = 0; i < 10; i++) begin
            send_uart_byte($urandom & 8'hFF);
        end

        // Wait for final frame to complete
        while (tx_busy) @(posedge clk);
        repeat (10) @(posedge clk);

        $display("-----------------------------------------");
        if (errors == 0 && rx_count == 14)
            $display("ALL %0d UART FRAMES & PROTOCOL CHECKS PASSED! (0 errors)", rx_count);
        else
            $display("UART TESTBENCH FAILED! Errors=%0d, Frames Received=%0d/14", errors, rx_count);

        $finish;
    end
endmodule
