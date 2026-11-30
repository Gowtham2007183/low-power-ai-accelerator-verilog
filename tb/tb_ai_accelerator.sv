// SystemVerilog Testbench for Low-Power AI Accelerator
// Loads test matrices, starts execution, monitors signals, 
// and validates outputs against a golden model.

`timescale 1ns/1ps

module tb_ai_accelerator;

    // Clock and Reset
    reg clk;
    reg rst_n;
    
    // Control interface
    reg        start;
    reg [5:0]  num_inputs;
    wire       busy;
    wire       done;
    
    // Host memory write interfaces
    reg         ext_wbuf_we;
    reg  [5:0]  ext_wbuf_addr;
    reg  [31:0] ext_wbuf_wdata;
    
    reg         ext_abuf_we;
    reg  [5:0]  ext_abuf_addr;
    reg  [31:0] ext_abuf_wdata;
    
    reg  [5:0]  ext_obuf_addr;
    wire [79:0] ext_obuf_rdata;

    // Instantiate Design Under Test (DUT)
    ai_accelerator_top dut (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .num_inputs(num_inputs),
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

    // Define matrices for test case
    // Weight Matrix W (4x4)
    reg [7:0] W[0:3][0:3];
    // Activation Matrix A (4x4)
    reg [7:0] A[0:3][0:3];
    // Golden Output Matrix Y = A x W (4x4)
    reg [19:0] Y_gold[0:3][0:3];

    initial begin
        // Initialize inputs
        clk             = 1'b0;
        rst_n           = 1'b0;
        start           = 1'b0;
        num_inputs      = 6'd4; // 4x4 matrix
        ext_wbuf_we     = 1'b0;
        ext_wbuf_addr   = 6'd0;
        ext_wbuf_wdata  = 32'd0;
        ext_abuf_we     = 1'b0;
        ext_abuf_addr   = 6'd0;
        ext_abuf_wdata  = 32'd0;
        ext_obuf_addr   = 6'd0;

        // VCD dumping for power analysis and debugging
        $dumpfile("ai_accel_sim.vcd");
        $dumpvars(0, tb_ai_accelerator);

        // 1. Reset Phase
        $display("[TB] Applying Reset...");
        #15;
        rst_n = 1'b1;
        #10;
        $display("[TB] Reset Released.");

        // 2. Initialize test matrices
        // Weight Matrix:
        //  1   2   3   4
        //  5   6   7   8
        //  9  10  11  12
        // 13  14  15  16
        W[0][0] = 8'd1;  W[0][1] = 8'd2;  W[0][2] = 8'd3;  W[0][3] = 8'd4;
        W[1][0] = 8'd5;  W[1][1] = 8'd6;  W[1][2] = 8'd7;  W[1][3] = 8'd8;
        W[2][0] = 8'd9;  W[2][1] = 8'd10; W[2][2] = 8'd11; W[2][3] = 8'd12;
        W[3][0] = 8'd13; W[3][1] = 8'd14; W[3][2] = 8'd15; W[3][3] = 8'd16;

        // Activation Matrix (contains zeros to test zero-skipping low-power logic):
        //  1   0   2   0
        //  0   3   0   4
        //  5   6   0   0
        //  0   0   7   8
        A[0][0] = 8'd1;  A[0][1] = 8'd0;  A[0][2] = 8'd2;  A[0][3] = 8'd0;
        A[1][0] = 8'd0;  A[1][1] = 8'd3;  A[1][2] = 8'd0;  A[1][3] = 8'd4;
        A[2][0] = 8'd5;  A[2][1] = 8'd6;  A[2][2] = 8'd0;  A[2][3] = 8'd0;
        A[3][0] = 8'd0;  A[3][1] = 8'd0;  A[3][2] = 8'd7;  A[3][3] = 8'd8;

        // Compute Golden Matrix multiplication Y_gold = A x W
        $display("[TB] Computing Golden Matrix Product...");
        for (int r = 0; r < 4; r = r + 1) begin
            for (int c = 0; c < 4; c = c + 1) begin
                Y_gold[r][c] = 20'd0;
                for (int k = 0; k < 4; k = k + 1) begin
                    Y_gold[r][c] = Y_gold[r][c] + (A[r][k] * W[k][c]);
                end
                $display("     Y_gold[%0d][%0d] = %0d", r, c, Y_gold[r][c]);
            end
        end

        // 3. Load Weights into Weight Buffer
        $display("[TB] Loading weights to Weight Buffer via Host Interface...");
        @(posedge clk);
        for (int i = 0; i < 4; i = i + 1) begin
            ext_wbuf_we    = 1'b1;
            ext_wbuf_addr  = i[5:0];
            // Pack 4 weights of a row into 32 bits
            ext_wbuf_wdata = {W[i][3], W[i][2], W[i][1], W[i][0]};
            @(posedge clk);
        end
        ext_wbuf_we = 1'b0;

        // 4. Load Activations into Activation Buffer
        $display("[TB] Loading activations to Activation Buffer via Host Interface...");
        for (int i = 0; i < 4; i = i + 1) begin
            ext_abuf_we    = 1'b1;
            ext_abuf_addr  = i[5:0];
            // Pack 4 activations of a row into 32 bits
            ext_abuf_wdata = {A[i][3], A[i][2], A[i][1], A[i][0]};
            @(posedge clk);
        end
        ext_abuf_we = 1'b0;
        @(posedge clk);

        // 5. Trigger Accelerator Execution
        $display("[TB] Triggering AI Accelerator...");
        start = 1'b1;
        @(posedge clk);
        start = 1'b0;
        
        // Wait for busy flag
        @(posedge busy);
        $display("[TB] Accelerator is busy computing...");

        // Wait for done flag
        @(posedge done);
        $display("[TB] Computation complete!");

        // 6. Read and Verify outputs from Output Buffer
        $display("[TB] Verifying computed outputs...");
        #10;
        for (int r = 0; r < 4; r = r + 1) begin
            ext_obuf_addr = r[5:0];
            #1; // Wait for memory read data logic
            @(posedge clk);
            
            // Extract the 20-bit partial sums
            logic [19:0] out_val0 = ext_obuf_rdata[19:0];
            logic [19:0] out_val1 = ext_obuf_rdata[39:20];
            logic [19:0] out_val2 = ext_obuf_rdata[59:40];
            logic [19:0] out_val3 = ext_obuf_rdata[79:60];

            $display("[TB] Row %0d output: [%0d, %0d, %0d, %0d]", r, out_val0, out_val1, out_val2, out_val3);
            
            // Assert values against golden model
            assert(out_val0 == Y_gold[r][0]) else $error("Mismatch at Row %0d Col 0! Expected %0d, got %0d", r, Y_gold[r][0], out_val0);
            assert(out_val1 == Y_gold[r][1]) else $error("Mismatch at Row %0d Col 1! Expected %0d, got %0d", r, Y_gold[r][1], out_val1);
            assert(out_val2 == Y_gold[r][2]) else $error("Mismatch at Row %0d Col 2! Expected %0d, got %0d", r, Y_gold[r][2], out_val2);
            assert(out_val3 == Y_gold[r][3]) else $error("Mismatch at Row %0d Col 3! Expected %0d, got %0d", r, Y_gold[r][3], out_val3);
        end

        $display("[TB] Verification TEST COMPLETED SUCCESSFULY!");
        $finish;
    end

endmodule
