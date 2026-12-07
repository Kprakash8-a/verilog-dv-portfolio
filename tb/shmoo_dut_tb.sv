`timescale 1ns / 1ps

module shmoo_dut_tb;
    logic        clk;
    logic        rst;
    logic [3:0]  addr;
    logic        wr_en, rd_en;
    logic [31:0] wr_data, rd_data;
    logic        pll_locked, hw_busy, hw_err_pulse;
    logic [31:0] ctrl_out;

    logic [3:0]  alu_a, alu_b, alu_res;
    logic [1:0]  alu_op;
    logic        alu_zero;

    int setup_violation = 0;

    // Instantiate real CSR Register File + 4-bit ALU together (Mini-SoC Subsystem)
    reg_file u_csr (
        .clk(clk), .rst(rst),
        .addr(addr), .wr_en(wr_en), .rd_en(rd_en),
        .wr_data(wr_data), .rd_data(rd_data),
        .pll_locked(pll_locked), .hw_busy(hw_busy),
        .hw_err_pulse(hw_err_pulse), .ctrl_out(ctrl_out)
    );

    alu_4bit u_alu (
        .a(alu_a), .b(alu_b), .op(alu_op),
        .result(alu_res), .zero(alu_zero)
    );

    initial clk = 0;
    always #5 clk = ~clk;

    initial begin
        // Read runtime corner flag passed from Python Shmoo runner
        if (!$value$plusargs("SETUP_VIOLATION=%d", setup_violation))
        setup_violation = 0;



        rst = 1; addr = 0; wr_en = 0; rd_en = 0; wr_data = 0;
        pll_locked = 1; hw_busy = 0; hw_err_pulse = 0;
        repeat (2) @(posedge clk);
        @(negedge clk) rst = 0;

        // 1. Configure ALU operands via CSR CTRL_REG (0x04)
        @(negedge clk);
        addr = 4'h4; wr_data = 32'h0000_0075; wr_en = 1; // a=7, b=5
        @(negedge clk);
        wr_en = 0;

        alu_a  = ctrl_out[3:0];
        alu_b  = ctrl_out[7:4];
        alu_op = 2'b00; // 7 + 5 = 12 (4'hC)
        #1;

        // 2. Check for timing/functional failure at this (Voltage, Freq) corner
        if (setup_violation != 0 || alu_res !== 4'hC) begin
            @(negedge clk) hw_err_pulse = 1'b1;
            @(negedge clk) hw_err_pulse = 1'b0;
        end

        // 3. Read CSR ERR_FLAG_REG (0x0C) just like a Post-Si JTAG/UART host
        @(negedge clk);
        addr = 4'hC; rd_en = 1;
        #1;
        if (rd_data[0] == 1'b1)
            $display("SHMOO_POINT: FAIL (ERR_FLAG_REG=0x%08h)", rd_data);
        else
            $display("SHMOO_POINT: PASS (ALU_RES=0x%0h, ERR_FLAG_REG=0x%08h)", alu_res, rd_data);

        $finish;
    end
endmodule
