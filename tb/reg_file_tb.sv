`timescale 1ns / 1ps

module reg_file_tb;
    logic        clk;
    logic        rst;
    logic [3:0]  addr;
    logic        wr_en;
    logic        rd_en;
    logic [31:0] wr_data;
    logic [31:0] rd_data;

    logic        pll_locked;
    logic        hw_busy;
    logic        hw_err_pulse;
    logic [31:0] ctrl_out;

    int errors = 0;

    reg_file uut (
        .clk(clk),
        .rst(rst),
        .addr(addr),
        .wr_en(wr_en),
        .rd_en(rd_en),
        .wr_data(wr_data),
        .rd_data(rd_data),
        .pll_locked(pll_locked),
        .hw_busy(hw_busy),
        .hw_err_pulse(hw_err_pulse),
        .ctrl_out(ctrl_out)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    // Bus Write Task
    task write_reg(input logic [3:0] a, input logic [31:0] data);
        begin
            @(negedge clk);
            addr    = a;
            wr_data = data;
            wr_en   = 1'b1;
            rd_en   = 1'b0;
            @(negedge clk);
            wr_en   = 1'b0;
        end
    endtask

    // Bus Read & Verify Task
    task check_reg(input logic [3:0] a, input logic [31:0] expected, input string label);
        begin
            @(negedge clk);
            addr  = a;
            wr_en = 1'b0;
            rd_en = 1'b1;
            #1; // Settle combinational read mux
            if (rd_data !== expected) begin
                $display("FAIL [%s] Addr=0x%0h | Expected: 0x%08h, Got: 0x%08h",
                         label, a, expected, rd_data);
                errors++;
            end
            @(negedge clk);
            rd_en = 1'b0;
        end
    endtask

    initial begin
        // Initialize inputs & assert reset
        rst = 1; addr = 0; wr_en = 0; rd_en = 0; wr_data = 0;
        pll_locked = 0; hw_busy = 0; hw_err_pulse = 0;
        repeat (2) @(posedge clk);
        @(negedge clk) rst = 0;

        // 1. Verify Reset Defaults
        check_reg(4'h0, 32'h2026_0001, "Reset_CHIP_ID");
        check_reg(4'h4, 32'h0000_0000, "Reset_CTRL");
        check_reg(4'hC, 32'h0000_0000, "Reset_ERR_FLAG");

        // 2. Read-Only (RO) Protection Test
        write_reg(4'h0, 32'hFFFF_FFFF); // Try overwriting CHIP_ID
        check_reg(4'h0, 32'h2026_0001, "RO_Protect_CHIP_ID");

        pll_locked = 1'b1;
        hw_busy    = 1'b1;
        write_reg(4'h8, 32'h0000_0000); // Try clearing STATUS_REG via bus write
        check_reg(4'h8, 32'h0000_0003, "RO_Live_STATUS");

        // 3. Walking-1s & Walking-0s Bit-Bash Test on CTRL_REG (RW)
        for (int i = 0; i < 32; i++) begin
            logic [31:0] walk1 = (32'h1 << i);
            logic [31:0] walk0 = ~walk1;

            write_reg(4'h4, walk1);
            check_reg(4'h4, walk1, "Walking_1s_CTRL");
            assert (ctrl_out === walk1) else errors++;

            write_reg(4'h4, walk0);
            check_reg(4'h4, walk0, "Walking_0s_CTRL");
        end

        // 4. Write-1-to-Clear (W1C) Protocol Verification
        @(negedge clk) hw_err_pulse = 1'b1;
        @(negedge clk) hw_err_pulse = 1'b0;
        check_reg(4'hC, 32'h0000_0001, "W1C_Latched_Error");

        write_reg(4'hC, 32'h0000_0000); // Writing 0 MUST NOT clear the error!
        check_reg(4'hC, 32'h0000_0001, "W1C_Ignore_Write0");

        write_reg(4'hC, 32'h0000_0001); // Writing 1 MUST clear the error!
        check_reg(4'hC, 32'h0000_0000, "W1C_Cleared_By_Write1");

        // 5. Invalid Address Decode Check
        check_reg(4'hF, 32'hDEAD_BEEF, "Unmapped_Addr_Decode");

        $display("-----------------------------------------");
        if (errors == 0)
            $display("ALL CSR REGISTER & POST-SI BRING-UP TESTS PASSED! (0 errors)");
        else
            $display("CSR TESTBENCH FAILED with %0d error(s).", errors);

        $finish;
    end
endmodule
