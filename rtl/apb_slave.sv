module apb_slave #(
  parameter int ADDR_WIDTH = 4,   // Byte-addressed: 0x0, 0x4, 0x8, 0xC
  parameter int DATA_WIDTH = 32
)(
  input  logic                  PCLK,
  input  logic                  PRESETn,
  input  logic                  PSEL,
  input  logic                  PENABLE,
  input  logic                  PWRITE,
  input  logic [ADDR_WIDTH-1:0] PADDR,
  input  logic [DATA_WIDTH-1:0] PWDATA,
  output logic [DATA_WIDTH-1:0] PRDATA,
  output logic                  PREADY,
  output logic                  PSLVERR
);

  // 4 x 32-bit internal registers (word-aligned at 0x0, 0x4, 0x8, 0xC)
  logic [DATA_WIDTH-1:0] regs [0:3];
  logic                  wait_done;

  // Flag error if address is out of range or not 4-byte aligned
  assign PSLVERR = (PSEL && PENABLE) && (PADDR[1:0] != 2'b00);

  always_ff @(posedge PCLK or negedge PRESETn) begin
    if (!PRESETn) begin
      for (int i = 0; i < 4; i++) regs[i] <= '0;
      PRDATA    <= '0;
      PREADY    <= 1'b0;
      wait_done <= 1'b0;
    end else begin
      if (PSEL && PENABLE && !wait_done) begin
        // First cycle of ACCESS phase: insert 1 wait state (PREADY stays 0)
        wait_done <= 1'b1;
        PREADY    <= 1'b1;

        if (PADDR[1:0] == 2'b00) begin
          if (PWRITE)
            regs[PADDR[3:2]] <= PWDATA;
          else
            PRDATA <= regs[PADDR[3:2]];
        end
      end else begin
        // Return PREADY and wait_done to 0 after transfer completes
        PREADY    <= 1'b0;
        wait_done <= 1'b0;
      end
    end
  end

endmodule
