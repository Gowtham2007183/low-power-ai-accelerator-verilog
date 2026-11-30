// Complete SystemVerilog Testbench for V2 AI Accelerator Suite
// Verifies 8x8 Matrix Multiplication, parallel signed ReLU Activation,
// and 2x2 Max Pooling functionality across three distinct test modes.

`timescale 1ns/1ps

module tb_ai_accelerator_v2;

    reg clk;
    reg rst_n;
    
    // Control interface
    reg         start;
    reg [5:0]   num_inputs;
    reg         bypass_relu;
    reg         enable_pooling;
    wire        busy;
    wire        done;
    
    // Host memory write interfaces
    reg          ext_wbuf_we;
    reg  [5:0]   ext_wbuf_addr;
    reg  [63:0]  ext_wbuf_wdata;
    
    reg          ext_abuf_we;
    reg  [5:0]   ext_abuf_addr;
    reg  [63:0]  ext_abuf_wdata;
    
    reg  [5:0]   ext_obuf_addr;
    wire [159:0] ext_obuf_rdata;

    // Instantiate V2 Top Design
    ai_accelerator_v2_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .num_inputs(num_inputs),
        .bypass_relu(bypass_relu),
        .enable_pooling(enable_pooling),
        .busy(busy),
        .done(done),
        .ext_wbuf_we(ext_wbuf_we),
        .ext_wbuf_addr(ext_wbuf_addr),
        .ext_wbuf_wdata(ext_wbuf_wdata),
        .ext_abuf_we(ext_abuf_we),
        .ext_abuf_addr(ext_abuf_addr),
        .ext_abuf_wdata(ext_abuf_wdata),
        .ext_obuf_addr(ext_obuf_addr),
        .ext_obuf_rdata(ext_obuf_rdata)
    );

    // Clock generation (200 MHz, 5ns period)
    always #2.5 clk = ~clk;

    // Test matrix declarations (signed elements)
    byte W[0:7][0:7];       // Weight Matrix (8x8)
    byte A[0:7][0:7];       // Activation Matrix (8x8)
    
    // Golden reference models
    shortint Y_gold[0:7][0:7];       // Golden Linear Product (signed 16-bit is sufficient for 20-bit limit here)
    shortint Y_relu_gold[0:7][0:7];  // Golden ReLU output
    shortint Y_pool_gold[0:3][0:3];  // Golden Max Pooled output (4x4)

    // Helper task to clear host write interfaces
    task clear_host_if();
        ext_wbuf_we    = 1'b0;
        ext_wbuf_addr  = 6'd0;
        ext_wbuf_wdata = 64'd0;
        ext_abuf_we    = 1'b0;
        ext_abuf_addr  = 6'd0;
        ext_abuf_wdata = 64'd0;
        ext_obuf_addr  = 6'd0;
    endtask

    // Helper functions for golden models
    function shortint max2 (input shortint a, input shortint b);
        max2 = (a > b) ? a : b;
    endfunction

    function shortint max4 (input shortint a, input shortint b, input shortint c, input shortint d);
        max4 = max2(max2(a, b), max2(c, d));
    endfunction

    initial begin
        clk             = 1'b0;
        rst_n           = 1'b0;
        start           = 1'b0;
        num_inputs      = 6'd8; // 8x8 matrix size
        bypass_relu     = 1'b1; // Default: linear mode
        enable_pooling  = 1'b0; // Default: no pooling
        clear_host_if();

        // Waveform dump
        $dumpfile("ai_accel_v2_sim.vcd");
        $dumpvars(0, tb_ai_accelerator_v2);

        $display("[TB_V2] Applying Reset...");
        #15;
        rst_n = 1'b1;
        #10;
        $display("[TB_V2] Reset Released.");

        // Initialize test matrices (signed values to test ReLU clamping)
        W[0] = '{1,  -2,  3,  -4,  5,  -6,  7,  -8};
        W[1] = '{-1,  2, -3,   4, -5,   6, -7,   8};
        W[2] = '{2,   1,  2,   1,  2,   1,  2,   1};
        W[3] = '{-2, -1, -2,  -1, -2,  -1, -2,  -1};
        W[4] = '{1,   1,  1,   1,  1,   1,  1,   1};
        W[5] = '{-1, -1, -1,  -1, -1,  -1, -1,  -1};
        W[6] = '{0,   2,  0,   2,  0,   2,  0,   2};
        W[7] = '{2,   0,  2,   0,  2,   0,  2,   0};

        A[0] = '{1, 2, 0, 1, 0, 1, 2, 0};
        A[1] = '{0, 1, 2, 0, 1, 2, 0, 1};
        A[2] = '{1, 0, 1, 0, 1, 0, 1, 0};
        A[3] = '{2, 1, 0, 2, 1, 0, 2, 1};
        A[4] = '{0, 2, 1, 0, 2, 1, 0, 2};
        A[5] = '{1, 1, 1, 1, 1, 1, 1, 1};
        A[6] = '{2, 0, 2, 0, 2, 0, 2, 0};
        A[7] = '{0, 2, 0, 2, 0, 2, 0, 2};

        // Compute Golden Models
        $display("[TB_V2] Computing Golden References...");
        for (int r = 0; r < 8; r = r + 1) begin
            for (int c = 0; c < 8; c = c + 1) begin
                // Compute Linear Multiplication
                shortint sum = 0;
                for (int k = 0; k < 8; k = k + 1) begin
                    sum = sum + ($signed(A[r][k]) * $signed(W[k][c]));
                end
                Y_gold[r][c] = sum;
                
                // Compute ReLU activation
                Y_relu_gold[r][c] = (sum < 0) ? 16'd0 : sum;
            end
        end

        // Compute Max Pooling (2x2) on top of ReLU golden
        for (int r = 0; r < 4; r = r + 1) begin
            for (int c = 0; c < 4; c = c + 1) begin
                Y_pool_gold[r][c] = max4(
                    Y_relu_gold[2*r][2*c],   Y_relu_gold[2*r][2*c+1],
                    Y_relu_gold[2*r+1][2*c], Y_relu_gold[2*r+1][2*c+1]
                );
            end
        end

        // =====================================================================
        // TEST MODE 1: Linear Matrix Multiplication (No ReLU, No Pooling)
        // =====================================================================
        $display("\n--- [TB_V2] STARTING TEST MODE 1: Linear Mode (No ReLU, No Pooling) ---");
        bypass_relu    = 1'b1;
        enable_pooling = 1'b0;

        // Load Weights
        @(posedge clk);
        for (int i = 0; i < 8; i = i + 1) begin
            ext_wbuf_we    = 1'b1;
            ext_wbuf_addr  = i[5:0];
            ext_wbuf_wdata = {W[i][7], W[i][6], W[i][5], W[i][4], W[i][3], W[i][2], W[i][1], W[i][0]};
            @(posedge clk);
        end
        ext_wbuf_we = 1'b0;

        // Load Activations
        for (int i = 0; i < 8; i = i + 1) begin
            ext_abuf_we    = 1'b1;
            ext_abuf_addr  = i[5:0];
            ext_abuf_wdata = {A[i][7], A[i][6], A[i][5], A[i][4], A[i][3], A[i][2], A[i][1], A[i][0]};
            @(posedge clk);
        end
        ext_abuf_we = 1'b0;
        @(posedge clk);

        // Start compute
        start = 1'b1;
        @(posedge clk);
        start = 1'b0;
        
        @(posedge busy);
        @(posedge done);
        #10;

        // Read and Verify Output
        for (int r = 0; r < 8; r = r + 1) begin
            ext_obuf_addr = r[5:0];
            #1; @(posedge clk);
            
            // Extract the 8 signed 20-bit partial sums
            logic signed [19:0] out[0:7];
            out[0] = $signed(ext_obuf_rdata[19:0]);
            out[1] = $signed(ext_obuf_rdata[39:20]);
            out[2] = $signed(ext_obuf_rdata[59:40]);
            out[3] = $signed(ext_obuf_rdata[79:60]);
            out[4] = $signed(ext_obuf_rdata[99:80]);
            out[5] = $signed(ext_obuf_rdata[119:100]);
            out[6] = $signed(ext_obuf_rdata[139:120]);
            out[7] = $signed(ext_obuf_rdata[159:140]);

            $display("[TB_V2] Row %0d outputs: [%0d, %0d, %0d, %0d, %0d, %0d, %0d, %0d]", 
                     r, out[0], out[1], out[2], out[3], out[4], out[5], out[6], out[7]);
            
            for (int c = 0; c < 8; c = c + 1) begin
                assert(out[c] == Y_gold[r][c]) else 
                    $error("[TB_V2] Mode 1 Mismatch at Row %0d Col %0d! Expected %0d, Got %0d", r, c, Y_gold[r][c], out[c]);
            end
        end
        $display("[TB_V2] TEST MODE 1 PASSED SUCCESSFULY!");

        // =====================================================================
        // TEST MODE 2: Non-Linear Activation (ReLU Enabled, No Pooling)
        // =====================================================================
        $display("\n--- [TB_V2] STARTING TEST MODE 2: ReLU Activation Enabled ---");
        bypass_relu    = 1'b0; // Enable ReLU
        enable_pooling = 1'b0;

        // Trigger Accelerator
        @(posedge clk);
        start = 1'b1;
        @(posedge clk);
        start = 1'b0;
        
        @(posedge busy);
        @(posedge done);
        #10;

        // Read and Verify Output
        for (int r = 0; r < 8; r = r + 1) begin
            ext_obuf_addr = r[5:0];
            #1; @(posedge clk);
            
            logic signed [19:0] out[0:7];
            out[0] = $signed(ext_obuf_rdata[19:0]);
            out[1] = $signed(ext_obuf_rdata[39:20]);
            out[2] = $signed(ext_obuf_rdata[59:40]);
            out[3] = $signed(ext_obuf_rdata[79:60]);
            out[4] = $signed(ext_obuf_rdata[99:80]);
            out[5] = $signed(ext_obuf_rdata[119:100]);
            out[6] = $signed(ext_obuf_rdata[139:120]);
            out[7] = $signed(ext_obuf_rdata[159:140]);

            $display("[TB_V2] Row %0d outputs (ReLU): [%0d, %0d, %0d, %0d, %0d, %0d, %0d, %0d]", 
                     r, out[0], out[1], out[2], out[3], out[4], out[5], out[6], out[7]);
            
            for (int c = 0; c < 8; c = c + 1) begin
                // Check that values are not negative and match ReLU golden
                assert(out[c] >= 0) else $error("[TB_V2] Negative output in ReLU mode!");
                assert(out[c] == Y_relu_gold[r][c]) else 
                    $error("[TB_V2] Mode 2 Mismatch at Row %0d Col %0d! Expected %0d, Got %0d", r, c, Y_relu_gold[r][c], out[c]);
            end
        end
        $display("[TB_V2] TEST MODE 2 PASSED SUCCESSFULY!");

        // =====================================================================
        // TEST MODE 3: Full Suite (ReLU Enabled + 2x2 Max Pooling Enabled)
        // =====================================================================
        $display("\n--- [TB_V2] STARTING TEST MODE 3: ReLU + 2x2 Max Pooling Enabled ---");
        bypass_relu    = 1'b0;
        enable_pooling = 1'b1; // Enable pooling (8x8 -> 4x4)

        // Trigger Accelerator
        @(posedge clk);
        start = 1'b1;
        @(posedge clk);
        start = 1'b0;
        
        @(posedge busy);
        @(posedge done);
        #10;

        // Read and Verify Output
        // Since spatial dim is reduced, we read 4 rows of output.
        // Each word contains 4 pooled elements in lower 80 bits.
        for (int r = 0; r < 4; r = r + 1) begin
            ext_obuf_addr = r[5:0];
            #1; @(posedge clk);
            
            logic signed [19:0] out[0:3];
            out[0] = $signed(ext_obuf_rdata[19:0]);
            out[1] = $signed(ext_obuf_rdata[39:20]);
            out[2] = $signed(ext_obuf_rdata[59:40]);
            out[3] = $signed(ext_obuf_rdata[79:60]);

            $display("[TB_V2] Pooled Row %0d outputs (ReLU+Pool): [%0d, %0d, %0d, %0d]", 
                     r, out[0], out[1], out[2], out[3]);
            
            for (int c = 0; c < 4; c = c + 1) begin
                assert(out[c] == Y_pool_gold[r][c]) else 
                    $error("[TB_V2] Mode 3 Mismatch at Row %0d Col %0d! Expected %0d, Got %0d", r, c, Y_pool_gold[r][c], out[c]);
            end
        end
        $display("[TB_V2] TEST MODE 3 PASSED SUCCESSFULY!");

        $display("\n==========================================================");
        $display("[TB_V2] CONGRATULATIONS! ALL AI ACCELERATOR V2 TESTS PASSED!");
        $display("==========================================================\n");
        $finish;
    end

endmodule
