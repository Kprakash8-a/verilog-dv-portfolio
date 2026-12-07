module counter_4bit (
    input  wire       clk,     // Clock signal
    input  wire       rst,     // Synchronous active-high reset
    input  wire       enable,  // Count only when enable = 1
    output reg  [3:0] count    // 4-bit stored state (0 to 15)
);

    // Triggers strictly on the rising edge (0 -> 1) of clk
    always @(posedge clk) begin
        if (rst) begin
            count <= 4'b0000;          // Reset state to 0
        end else if (enable) begin
            count <= count + 4'd1;     // Increment state by 1
        end
        // If rst=0 and enable=0, 'count' automatically holds its previous value!
    end

endmodule
