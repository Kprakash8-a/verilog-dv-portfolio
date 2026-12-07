module seq_detector_1011 (
    input  logic clk,
    input  logic rst,
    input  logic in_bit,
    output logic detected
);

    // Enumerated states make waveforms and debugging readable
    typedef enum logic [2:0] {
        S0 = 3'd0, // Idle
        S1 = 3'd1, // Saw "1"
        S2 = 3'd2, // Saw "10"
        S3 = 3'd3  // Saw "101"
    } state_t;

    state_t current_state, next_state;

    // 1. Sequential State Register (updates on rising clock edge)
    always_ff @(posedge clk) begin
        if (rst)
            current_state <= S0;
        else
            current_state <= next_state;
    end

    // 2. Combinational Next-State & Mealy Output Logic
    always_comb begin
        next_state = S0;
        detected   = 1'b0;

        case (current_state)
            S0: begin
                if (in_bit) next_state = S1;
                else        next_state = S0;
            end

            S1: begin
                if (in_bit) next_state = S1; // "11" -> still have trailing "1"
                else        next_state = S2; // "10"
            end

            S2: begin
                if (in_bit) next_state = S3; // "101"
                else        next_state = S0; // "100" -> broken sequence
            end

            S3: begin
                if (in_bit) begin
                    detected   = 1'b1;       // Full "1011" matched!
                    next_state = S1;         // OVERLAP: trailing '1' counts as first bit of next sequence
                end else begin
                    next_state = S2;         // OVERLAP: "1010" -> trailing "10" keeps us in S2!
                end
            end

            default: next_state = S0;
        endcase
    end

endmodule
