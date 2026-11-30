// Top-level Wrapper for the Low-Power AI Accelerator
// Integrates SRAM Buffers, FSM Controller, Systolic Array, 
// and Input/Output Skewing/Deskewing logic.

module ai_accelerator_top (
    input  wire        clk,
    input  wire        rst_n,
    
    // Control interface
    input  wire        start,
    input  wire [5:0]  num_inputs,       // Matrix dimension size (e.g. 4 for 4x4)
    output wire        busy,
    output wire        done,
    
    // External Host interface for Weight Buffer
    input  wire        ext_wbuf_we,
    input  wire [5:0]  ext_wbuf_addr,
    input  wire [31:0] ext_wbuf_wdata,
    
    // External Host interface for Activation Buffer
    input  wire        ext_abuf_we,
    input  wire [5:0]  ext_abuf_addr,
    input  wire [31:0] ext_abuf_wdata,
    
    // External Host interface for Output Buffer
    input  wire [5:0]  ext_obuf_addr,
    output wire [79:0] ext_obuf_rdata
);

    // Internal wires from FSM controller
    wire [5:0]  wbuf_addr;
    wire [5:0]  abuf_addr;
    wire        abuf_rd_en;
    wire [3:0]  load_weight_row;
    wire        obuf_we;
    wire [5:0]  obuf_addr;

    // SRAM Buffer wires
    wire [31:0] wbuf_rdata;
    wire [31:0] abuf_rdata;
    wire [79:0] obuf_wdata;

    // 1. Multiplex memory interfaces between host and accelerator controller
    wire        wbuf_sel_we   = busy ? 1'b0 : ext_wbuf_we;
    wire [5:0]  wbuf_sel_addr = busy ? wbuf_addr : ext_wbuf_addr;
    
    wire        abuf_sel_we   = busy ? 1'b0 : ext_abuf_we;
    wire [5:0]  abuf_sel_addr = busy ? abuf_addr : ext_abuf_addr;
    
    wire        obuf_sel_we   = busy ? obuf_we : 1'b0;
    wire [5:0]  obuf_sel_addr = busy ? obuf_addr : ext_obuf_addr;

    // Instantiate Weight Buffer
    weight_buffer u_weight_buf (
        .clk(clk),
        .we(wbuf_sel_we),
        .addr(wbuf_sel_addr),
        .wdata(ext_wbuf_wdata),
        .rdata(wbuf_rdata)
    );

    // Instantiate Activation Buffer
    activation_buffer u_act_buf (
        .clk(clk),
        .we(abuf_sel_we),
        .addr(abuf_sel_addr),
        .wdata(ext_abuf_wdata),
        .rdata(abuf_rdata)
    );

    // Instantiate Output Buffer
    output_buffer u_out_buf (
        .clk(clk),
        .we(obuf_sel_we),
        .addr(obuf_sel_addr),
        .wdata(obuf_wdata),
        .rdata(ext_obuf_rdata)
    );

    // Instantiate FSM Controller
    controller u_ctrl (
        .clk(clk),
        .rst_n(rst_n),
        .start(start),
        .num_inputs(num_inputs),
        .wbuf_addr(wbuf_addr),
        .abuf_addr(abuf_addr),
        .abuf_rd_en(abuf_rd_en),
        .load_weight_row(load_weight_row),
        .obuf_we(obuf_we),
        .obuf_addr(obuf_addr),
        .busy(busy),
        .done(done)
    );

    // 2. Input Skewing Register Logic
    // Read data from SRAM is valid 1 cycle after abuf_rd_en
    reg abuf_rd_en_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            abuf_rd_en_q <= 1'b0;
        end else begin
            abuf_rd_en_q <= abuf_rd_en;
        end
    end

    // Split read activation data or feed 0 when read is inactive
    wire [7:0] act_val0 = abuf_rd_en_q ? abuf_rdata[7:0]   : 8'd0;
    wire [7:0] act_val1 = abuf_rd_en_q ? abuf_rdata[15:8]  : 8'd0;
    wire [7:0] act_val2 = abuf_rd_en_q ? abuf_rdata[23:16] : 8'd0;
    wire [7:0] act_val3 = abuf_rd_en_q ? abuf_rdata[31:24] : 8'd0;

    // Delay registers for activation skewing
    reg [7:0] act_r1_d1;
    reg [7:0] act_r2_d1, act_r2_d2;
    reg [7:0] act_r3_d1, act_r3_d2, act_r3_d3;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            act_r1_d1 <= 8'd0;
            act_r2_d1 <= 8'd0;
            act_r2_d2 <= 8'd0;
            act_r3_d1 <= 8'd0;
            act_r3_d2 <= 8'd0;
            act_r3_d3 <= 8'd0;
        end else begin
            act_r1_d1 <= act_val1;
            
            act_r2_d1 <= act_val2;
            act_r2_d2 <= act_r2_d1;
            
            act_r3_d1 <= act_val3;
            act_r3_d2 <= act_r3_d1;
            act_r3_d3 <= act_r3_d2;
        end
    end

    // Skewed activations fed into systolic array rows
    wire [7:0] array_act_r0 = act_val0;
    wire [7:0] array_act_r1 = act_r1_d1;
    wire [7:0] array_act_r2 = act_r2_d2;
    wire [7:0] array_act_r3 = act_r3_d3;

    // 3. Systolic Array Connections
    wire [19:0] array_out_psum0;
    wire [19:0] array_out_psum1;
    wire [19:0] array_out_psum2;
    wire [19:0] array_out_psum3;

    systolic_array u_array (
        .clk(clk),
        .rst_n(rst_n),
        .load_weight_row(load_weight_row),
        
        // Connect columns to weight buffer splits
        .in_weight_col0(wbuf_rdata[7:0]),
        .in_weight_col1(wbuf_rdata[15:8]),
        .in_weight_col2(wbuf_rdata[23:16]),
        .in_weight_col3(wbuf_rdata[31:24]),
        
        // Connect rows to skewed activation inputs
        .in_act_row0(array_act_r0),
        .in_act_row1(array_act_r1),
        .in_act_row2(array_act_r2),
        .in_act_row3(array_act_r3),
        
        // Top boundary partial sums tied to 0
        .in_psum_col0(20'd0),
        .in_psum_col1(20'd0),
        .in_psum_col2(20'd0),
        .in_psum_col3(20'd0),
        
        // Row activation outputs (not used in weight-stationary top)
        .out_act_row0(),
        .out_act_row1(),
        .out_act_row2(),
        .out_act_row3(),
        
        // Column outputs
        .out_psum_col0(array_out_psum0),
        .out_psum_col1(array_out_psum1),
        .out_psum_col2(array_out_psum2),
        .out_psum_col3(array_out_psum3)
    );

    // 4. Output Deskewing Register Logic
    // Shift registers to delay columns so they align in the same write cycle
    reg [19:0] psum_c0_d1, psum_c0_d2, psum_c0_d3;
    reg [19:0] psum_c1_d1, psum_c1_d2;
    reg [19:0] psum_c2_d1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            psum_c0_d1 <= 20'd0;
            psum_c0_d2 <= 20'd0;
            psum_c0_d3 <= 20'd0;
            
            psum_c1_d1 <= 20'd0;
            psum_c1_d2 <= 20'd0;
            
            psum_c2_d1 <= 20'd0;
        end else begin
            // Column 0 is delayed by 3 cycles
            psum_c0_d1 <= array_out_psum0;
            psum_c0_d2 <= psum_c0_d1;
            psum_c0_d3 <= psum_c0_d2;
            
            // Column 1 is delayed by 2 cycles
            psum_c1_d1 <= array_out_psum1;
            psum_c1_d2 <= psum_c1_d1;
            
            // Column 2 is delayed by 1 cycle
            psum_c2_d1 <= array_out_psum2;
        end
    end

    // Output bus to write to the output buffer
    assign obuf_wdata = {
        array_out_psum3,   // Column 3 (0 delay)
        psum_c2_d1,        // Column 2 (1 delay)
        psum_c1_d2,        // Column 1 (2 delay)
        psum_c0_d3         // Column 0 (3 delay)
    };

endmodule
