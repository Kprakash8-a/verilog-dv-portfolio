module reg_file (
    input  logic        clk,
    input  logic        rst,

    // Simple Memory-Mapped Bus Interface (models APB / JTAG CSR access)
    input  logic [3:0]  addr,       // Byte address: 0x0, 0x4, 0x8, 0xC
    input  logic        wr_en,      // 1 = Write transaction
    input  logic        rd_en,      // 1 = Read transaction
    input  logic [31:0] wr_data,    // Data written by host/Python
    output logic [31:0] rd_data,    // Data read back by host/Python

    // Internal Hardware Sideband Signals
    input  logic        pll_locked,   // Live hardware status pin
    input  logic        hw_busy,      // Live hardware status pin
    input  logic        hw_err_pulse, // 1-cycle hardware error pulse
    output logic [31:0] ctrl_out      // Drives internal chip configuration
);

    localparam logic [31:0] CHIP_ID = 32'h2026_0001;

    // Internal Storage Registers
    logic [31:0] ctrl_reg;
    logic        err_flag_bit0;

    assign ctrl_out = ctrl_reg;

    // --- 1. Synchronous Write & Hardware Flag Update Logic ---
    always_ff @(posedge clk) begin
        if (rst) begin
            ctrl_reg      <= 32'h0000_0000;
            err_flag_bit0 <= 1'b0;
        end else begin
            // Hardware error pulse sets the W1C error bit
            if (hw_err_pulse) begin
                err_flag_bit0 <= 1'b1;
            end

            // Host Bus Write Transactions
            if (wr_en) begin
                case (addr)
                    4'h0: ; // CHIP_ID_REG is Read-Only (RO) -> Ignore writes!
                    4'h4: ctrl_reg <= wr_data; // CTRL_REG is Read/Write (RW)
                    4'h8: ; // STATUS_REG is Read-Only (RO) -> Ignore writes!
                    4'hC: begin
                        // W1C (Write-1-to-Clear): Writing '1' clears bit 0; writing '0' keeps it!
                        if (wr_data[0] == 1'b1 && !hw_err_pulse)
                            err_flag_bit0 <= 1'b0;
                    end
                    default: ; // Unmapped addresses ignore writes
                endcase
            end
        end
    end

    // --- 2. Read Multiplexer ---
    always_comb begin
        rd_data = 32'h0000_0000;
        if (rd_en) begin
            case (addr)
                4'h0: rd_data = CHIP_ID;
                4'h4: rd_data = ctrl_reg;
                4'h8: rd_data = {30'd0, hw_busy, pll_locked};
                4'hC: rd_data = {31'd0, err_flag_bit0};
                default: rd_data = 32'hDEAD_BEEF; // Standard debug pattern for invalid address
            endcase
        end
    end

endmodule
