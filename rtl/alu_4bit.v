module alu_4bit (
    input  wire [3:0] a,       // 4-bit operand A
    input  wire [3:0] b,       // 4-bit operand B
    input  wire [1:0] op,      // 2-bit operation selector
    output reg  [3:0] result,  // Must be 'reg' because it is assigned in 'always'
    output reg        zero     // Flag: 1 if result is 0, else 0
);

    // @(*) automatically triggers whenever a, b, or op changes
    always @(*) begin
        case (op)
            2'b00: result = a + b;   // Add
            2'b01: result = a - b;   // Subtract
            2'b10: result = a & b;   // Bitwise AND
            2'b11: result = a | b;   // Bitwise OR
            default: result = 4'b0000;
        endcase

        // Example of an if/else check inside the same combinational block
        if (result == 4'b0000)
            zero = 1'b1;
        else
            zero = 1'b0;
    end

endmodule
