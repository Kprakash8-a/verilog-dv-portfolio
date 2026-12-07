module uart_tx #(
    parameter int CLKS_PER_BIT = 8  // Number of system clocks per UART bit
)(
    input  logic       clk,
    input  logic       rst,
    input  logic       tx_start,    // Pulse high for 1 clock to begin transmission
    input  logic [7:0] tx_data,     // 8-bit byte to transmit
    output logic       tx_serial,   // Serial output line
    output logic       tx_busy      // High while transmitting a frame
);

    typedef enum logic [1:0] {
        IDLE  = 2'd0,
        START = 2'd1,
        DATA  = 2'd2,
        STOP  = 2'd3
    } state_t;

    state_t state;
    logic [$clog2(CLKS_PER_BIT)-1:0] clk_cnt;
    logic [2:0] bit_idx;
    logic [7:0] data_shift;

    always_ff @(posedge clk) begin
        if (rst) begin
            state      <= IDLE;
            tx_serial  <= 1'b1; // UART idle line is always HIGH
            tx_busy    <= 1'b0;
            clk_cnt    <= '0;
            bit_idx    <= 3'd0;
            data_shift <= 8'h00;
        end else begin
            case (state)
                IDLE: begin
                    tx_serial <= 1'b1;
                    clk_cnt   <= '0;
                    bit_idx   <= 3'd0;

                    if (tx_start) begin
                        data_shift <= tx_data; // Latch input byte
                        tx_busy    <= 1'b1;
                        state      <= START;
                    end else begin
                        tx_busy    <= 1'b0;
                    end
                end

                START: begin
                    tx_serial <= 1'b0; // Drive Start Bit (0)
                    if (clk_cnt == CLKS_PER_BIT - 1) begin
                        clk_cnt <= '0;
                        state   <= DATA;
                    end else begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end
                end

                DATA: begin
                    tx_serial <= data_shift[bit_idx]; // Send LSB first
                    if (clk_cnt == CLKS_PER_BIT - 1) begin
                        clk_cnt <= '0;
                        if (bit_idx == 3'd7) begin
                            bit_idx <= 3'd0;
                            state   <= STOP;
                        end else begin
                            bit_idx <= bit_idx + 1'b1;
                        end
                    end else begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end
                end

                STOP: begin
                    tx_serial <= 1'b1; // Drive Stop Bit (1)
                    if (clk_cnt == CLKS_PER_BIT - 1) begin
                        clk_cnt <= '0;
                        tx_busy <= 1'b0;
                        state   <= IDLE;
                    end else begin
                        clk_cnt <= clk_cnt + 1'b1;
                    end
                end

                default: state <= IDLE;
            endcase
        end
    end

endmodule
