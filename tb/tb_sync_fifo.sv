module tb_sync_fifo;
  localparam int DATA_WIDTH = 8;
  localparam int DEPTH      = 8;

  logic                  clk;
  logic                  rst_n;
  logic                  wr_en;
  logic [DATA_WIDTH-1:0] wr_data;
  logic                  rd_en;
  logic [DATA_WIDTH-1:0] rd_data;
  logic                  full;
  logic                  empty;

  logic [DATA_WIDTH-1:0] ref_q[$];
  logic [DATA_WIDTH-1:0] expected_data;
  int                    error_count = 0;

  sync_fifo #(.DATA_WIDTH(DATA_WIDTH), .DEPTH(DEPTH)) dut (
    .clk(clk), .rst_n(rst_n),
    .wr_en(wr_en), .wr_data(wr_data),
    .rd_en(rd_en), .rd_data(rd_data),
    .full(full), .empty(empty)
  );

  initial clk = 0;
  always #5 clk = ~clk;

  // Helper task: write 1 byte cleanly on a single clock cycle
    task automatic write_byte(input logic [DATA_WIDTH-1:0] val);
    bit can_write;
    @(negedge clk);
    wr_en     = 1;
    rd_en     = 0;
    wr_data   = val;
    can_write = !full;   // Check full BEFORE the clock edge latches the data!
    @(posedge clk);
    #1;
    if (can_write) ref_q.push_back(val);
    @(negedge clk);
    wr_en = 0;
  endtask


  // Helper task: read 1 byte cleanly and compare against golden queue
  task automatic read_and_check(input string tag);
    @(negedge clk);
    wr_en = 0;
    rd_en = 1;
    @(posedge clk);
    #1;
    expected_data = ref_q.pop_front();
    if (rd_data !== expected_data) begin
      $error("[%s] Mismatch: expected 0x%02h, got 0x%02h", tag, expected_data, rd_data);
      error_count++;
    end else begin
      $display("[PASS] %s matched: 0x%02h", tag, rd_data);
    end
    @(negedge clk);
    rd_en = 0;
  endtask

  initial begin
    $dumpfile("fifo_wave.vcd");
    $dumpvars(0, tb_sync_fifo);

    // 1. Reset check
    rst_n = 0; wr_en = 0; rd_en = 0; wr_data = 0;
    repeat (2) @(posedge clk);
    rst_n = 1;
    @(posedge clk);
    if (!empty || full) begin
      $error("Reset failed: expected empty=1, full=0");
      error_count++;
    end

    // 2. Fill FIFO (8 writes) + 1 overflow attempt
    for (int i = 0; i < DEPTH + 1; i++) begin
      write_byte(8'hA0 + i[7:0]);
    end
    if (!full) begin
      $error("Full flag failed");
      error_count++;
    end else begin
      $display("[PASS] FIFO reached FULL state and blocked overflow.");
    end

    // 3. Drain all 8 bytes
    for (int i = 0; i < DEPTH; i++) begin
      read_and_check("Drain");
    end
    if (!empty) begin
      $error("Empty flag failed after drain");
      error_count++;
    end else begin
      $display("[PASS] FIFO returned to EMPTY state.");
    end

    // 4. Simultaneous Read & Write (Pointer Wrap-Around Stress Test)
    for (int i = 0; i < 4; i++) begin
      write_byte(8'hB0 + i[7:0]); // Pre-load 4 bytes
    end

    for (int i = 0; i < 6; i++) begin
      @(negedge clk);
      wr_en   = 1;
      rd_en   = 1;
      wr_data = 8'hC0 + i[7:0];
      @(posedge clk);
      #1;
      ref_q.push_back(wr_data);
      expected_data = ref_q.pop_front();
      if (rd_data !== expected_data || full || empty) begin
        $error("[Simul R/W %0d] expected 0x%02h, got 0x%02h (full=%0b empty=%0b)",
               i, expected_data, rd_data, full, empty);
        error_count++;
      end else begin
        $display("[PASS] Simul R/W cycle %0d matched: 0x%02h", i, rd_data);
      end
    end
    @(negedge clk);
    wr_en = 0;
    rd_en = 0;

    // Drain remaining 4 bytes
    for (int i = 0; i < 4; i++) begin
      read_and_check("Post-Simul Drain");
    end

    if (error_count == 0 && empty && ref_q.size() == 0)
      $display("=== ALL SYNC FIFO TESTS PASSED ===");
    else
      $display("=== SYNC FIFO FAILED WITH %0d ERRORS ===", error_count);

    $finish;
  end
endmodule
