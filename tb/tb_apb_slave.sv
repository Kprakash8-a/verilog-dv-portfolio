module tb_apb_slave;
  localparam int ADDR_WIDTH = 4;
  localparam int DATA_WIDTH = 32;

  logic                  PCLK;
  logic                  PRESETn;
  logic                  PSEL;
  logic                  PENABLE;
  logic                  PWRITE;
  logic [ADDR_WIDTH-1:0] PADDR;
  logic [DATA_WIDTH-1:0] PWDATA;
  logic [DATA_WIDTH-1:0] PRDATA;
  logic                  PREADY;
  logic                  PSLVERR;

  // Golden reference model for the 4 registers
  logic [DATA_WIDTH-1:0] ref_regs [0:3];
  int                    error_count = 0;

  apb_slave #(.ADDR_WIDTH(ADDR_WIDTH), .DATA_WIDTH(DATA_WIDTH)) dut (
    .PCLK(PCLK), .PRESETn(PRESETn),
    .PSEL(PSEL), .PENABLE(PENABLE), .PWRITE(PWRITE),
    .PADDR(PADDR), .PWDATA(PWDATA),
    .PRDATA(PRDATA), .PREADY(PREADY), .PSLVERR(PSLVERR)
  );

  // 10ns clock
  initial PCLK = 0;
  always #5 PCLK = ~PCLK;

  // APB Write Transaction Task (IDLE -> SETUP -> ACCESS + wait for PREADY)
  task automatic apb_write(input logic [ADDR_WIDTH-1:0] addr, input logic [DATA_WIDTH-1:0] data);
    // SETUP phase (1 cycle)
    @(negedge PCLK);
    PSEL    = 1'b1;
    PENABLE = 1'b0;
    PWRITE  = 1'b1;
    PADDR   = addr;
    PWDATA  = data;

    // ACCESS phase
    @(negedge PCLK);
    PENABLE = 1'b1;

    // Wait until slave asserts PREADY at posedge PCLK
    @(posedge PCLK);
    while (!PREADY) @(posedge PCLK);

    if (!PSLVERR && addr[1:0] == 2'b00)
      ref_regs[addr[3:2]] = data;

    // Return to IDLE
    @(negedge PCLK);
    PSEL    = 1'b0;
    PENABLE = 1'b0;
    PWRITE  = 1'b0;
  endtask

  // APB Read Transaction Task + Self-Check
  task automatic apb_read_check(input logic [ADDR_WIDTH-1:0] addr, input bit expect_err = 0);
    logic [DATA_WIDTH-1:0] expected;

    // SETUP phase
    @(negedge PCLK);
    PSEL    = 1'b1;
    PENABLE = 1'b0;
    PWRITE  = 1'b0;
    PADDR   = addr;

    // ACCESS phase
    @(negedge PCLK);
    PENABLE = 1'b1;

    // Wait for PREADY
    @(posedge PCLK);
    while (!PREADY) @(posedge PCLK);
    #1;

    if (expect_err) begin
      if (!PSLVERR) begin
        $error("[FAIL] Expected PSLVERR=1 for unaligned addr 0x%0h, got 0", addr);
        error_count++;
      end else begin
        $display("[PASS] Unaligned addr 0x%0h correctly triggered PSLVERR=1", addr);
      end
    end else begin
      expected = ref_regs[addr[3:2]];
      if (PRDATA !== expected || PSLVERR) begin
        $error("[FAIL] Addr 0x%0h: expected 0x%08h, got 0x%08h (PSLVERR=%0b)",
               addr, expected, PRDATA, PSLVERR);
        error_count++;
      end else begin
        $display("[PASS] Read Addr 0x%0h matched: 0x%08h (with wait-state PREADY)", addr, PRDATA);
      end
    end

    // Return to IDLE
    @(negedge PCLK);
    PSEL    = 1'b0;
    PENABLE = 1'b0;
  endtask

  initial begin
    $dumpfile("apb_wave.vcd");
    $dumpvars(0, tb_apb_slave);

    // 1. Reset
    PRESETn = 0; PSEL = 0; PENABLE = 0; PWRITE = 0; PADDR = 0; PWDATA = 0;
    repeat (2) @(posedge PCLK);
    PRESETn = 1;
    @(posedge PCLK);

    // 2. Write to all 4 word-aligned registers (0x0, 0x4, 0x8, 0xC)
    apb_write(4'h0, 32'hDEAD_BEEF);
    apb_write(4'h4, 32'hCAFE_1234);
    apb_write(4'h8, 32'h1234_5678);
    apb_write(4'hC, 32'hABCD_EF01);

    // 3. Read back all 4 registers and verify data + wait states
    apb_read_check(4'h0);
    apb_read_check(4'h4);
    apb_read_check(4'h8);
    apb_read_check(4'hC);

    // 4. Negative Test: Unaligned address (0x2) should assert PSLVERR
    apb_read_check(4'h2, 1'b1);

    if (error_count == 0)
      $display("=== ALL AMBA APB SLAVE TESTS PASSED ===");
    else
      $display("=== AMBA APB SLAVE FAILED WITH %0d ERRORS ===", error_count);

    $finish;
  end
endmodule
