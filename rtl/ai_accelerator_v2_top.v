// Top-level Wrapper for V2 AI Accelerator
// Configured with signed (INT8) datapath, FSM controller, 8x8 array,
// parallel signed ReLU activation blocks, and Max Pooling logic.

module ai_accelerator_v2_top (
    input  wire         clk,
    input  wire         rst_n,
    
    // Control interface
    input  wire         start,
    input  wire [5:0]   num_inputs,       // Matrix dimension size (e.g. 8 for 8x8)
    input  wire         bypass_relu,      // Bypass non-linear ReLU activation
    input  wire         enable_pooling,   // Enable spatial 2x2 Max Pooling
    output wire         busy,
    output wire         done,
    
    // External Host interface for Weight Buffer
    input  wire         ext_wbuf_we,
    input  wire [5:0]   ext_wbuf_addr,
    input  wire [63:0]  ext_wbuf_wdata,
    
    // External Host interface for Activation Buffer
    input  wire         ext_abuf_we,
    input  wire [5:0]   ext_abuf_addr,
    input  wire [63:0]  ext_abuf_wdata,
    
    // External Host interface for Output Buffer
    input  wire [5:0]   ext_obuf_addr,
    output wire [159:0] ext_obuf_rdata
);

    // Internal wires from FSM controller
    wire [5:0]   wbuf_addr;
    wire [5:0]   abuf_addr;
    wire         abuf_rd_en;
    wire [7:0]   load_weight_row;
    wire         obuf_we;
    wire [5:0]   obuf_addr;

    // SRAM Buffer wires
    wire [63:0]  wbuf_rdata;
    wire [63:0]  abuf_rdata;
    wire [159:0] obuf_wdata;

    // Multiplex memory interfaces between host and accelerator controller
    wire         wbuf_sel_we   = busy ? 1'b0 : ext_wbuf_we;
    wire [5:0]   wbuf_sel_addr = busy ? wbuf_addr : ext_wbuf_addr;
    
    wire         abuf_sel_we   = busy ? 1'b0 : ext_abuf_we;
    wire [5:0]   abuf_sel_addr = busy ? abuf_addr : ext_abuf_addr;

    // Instantiate Weight Buffer V2
    weight_buffer_v2 u_weight_buf (
        .clk(clk),
        .we(wbuf_sel_we),
        .addr(wbuf_sel_addr),
        .wdata(ext_wbuf_wdata),
        .rdata(wbuf_rdata)
    );

    // Instantiate Activation Buffer V2
    activation_buffer_v2 u_act_buf (
        .clk(clk),
        .we(abuf_sel_we),
        .addr(abuf_sel_addr),
        .wdata(ext_abuf_wdata),
        .rdata(abuf_rdata)
    );

    // 1. Input Skewing Register Logic
    reg abuf_rd_en_q;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            abuf_rd_en_q <= 1'b0;
        end else begin
            abuf_rd_en_q <= abuf_rd_en;
        end
    end

    // Split read activation data or feed 0 when read is inactive (signed)
    wire signed [7:0] act_val0 = abuf_rd_en_q ? abuf_rdata[7:0]   : 8'd0;
    wire signed [7:0] act_val1 = abuf_rd_en_q ? abuf_rdata[15:8]  : 8'd0;
    wire signed [7:0] act_val2 = abuf_rd_en_q ? abuf_rdata[23:16] : 8'd0;
    wire signed [7:0] act_val3 = abuf_rd_en_q ? abuf_rdata[31:24] : 8'd0;
    wire signed [7:0] act_val4 = abuf_rd_en_q ? abuf_rdata[39:32] : 8'd0;
    wire signed [7:0] act_val5 = abuf_rd_en_q ? abuf_rdata[47:40] : 8'd0;
    wire signed [7:0] act_val6 = abuf_rd_en_q ? abuf_rdata[55:48] : 8'd0;
    wire signed [7:0] act_val7 = abuf_rd_en_q ? abuf_rdata[63:56] : 8'd0;

    // Delay registers for activation skewing (signed)
    reg signed [7:0] act_r1_d1;
    reg signed [7:0] act_r2_d1, act_r2_d2;
    reg signed [7:0] act_r3_d1, act_r3_d2, act_r3_d3;
    reg signed [7:0] act_r4_d1, act_r4_d2, act_r4_d3, act_r4_d4;
    reg signed [7:0] act_r5_d1, act_r5_d2, act_r5_d3, act_r5_d4, act_r5_d5;
    reg signed [7:0] act_r6_d1, act_r6_d2, act_r6_d3, act_r6_d4, act_r6_d5, act_r6_d6;
    reg signed [7:0] act_r7_d1, act_r7_d2, act_r7_d3, act_r7_d4, act_r7_d5, act_r7_d6, act_r7_d7;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            act_r1_d1 <= 8'd0;
            act_r2_d1 <= 8'd0; act_r2_d2 <= 8'd0;
            act_r3_d1 <= 8'd0; act_r3_d2 <= 8'd0; act_r3_d3 <= 8'd0;
            act_r4_d1 <= 8'd0; act_r4_d2 <= 8'd0; act_r4_d3 <= 8'd0; act_r4_d4 <= 8'd0;
            act_r5_d1 <= 8'd0; act_r5_d2 <= 8'd0; act_r5_d3 <= 8'd0; act_r5_d4 <= 8'd0; act_r5_d5 <= 8'd0;
            act_r6_d1 <= 8'd0; act_r6_d2 <= 8'd0; act_r6_d3 <= 8'd0; act_r6_d4 <= 8'd0; act_r6_d5 <= 8'd0; act_r6_d6 <= 8'd0;
            act_r7_d1 <= 8'd0; act_r7_d2 <= 8'd0; act_r7_d3 <= 8'd0; act_r7_d4 <= 8'd0; act_r7_d5 <= 8'd0; act_r7_d6 <= 8'd0; act_r7_d7 <= 8'd0;
        end else begin
            act_r1_d1 <= act_val1;
            
            act_r2_d1 <= act_val2;
            act_r2_d2 <= act_r2_d1;
            
            act_r3_d1 <= act_val3;
            act_r3_d2 <= act_r3_d1;
            act_r3_d3 <= act_r3_d2;
            
            act_r4_d1 <= act_val4;
            act_r4_d2 <= act_r4_d1;
            act_r4_d3 <= act_r4_d2;
            act_r4_d4 <= act_r4_d3;
            
            act_r5_d1 <= act_val5;
            act_r5_d2 <= act_r5_d1;
            act_r5_d3 <= act_r5_d2;
            act_r5_d4 <= act_r5_d3;
            act_r5_d5 <= act_r5_d4;
            
            act_r6_d1 <= act_val6;
            act_r6_d2 <= act_r6_d1;
            act_r6_d3 <= act_r6_d2;
            act_r6_d4 <= act_r6_d3;
            act_r6_d5 <= act_r6_d4;
            act_r6_d6 <= act_r6_d5;
            
            act_r7_d1 <= act_val7;
            act_r7_d2 <= act_r7_d1;
            act_r7_d3 <= act_r7_d2;
            act_r7_d4 <= act_r7_d3;
            act_r7_d5 <= act_r7_d4;
            act_r7_d6 <= act_r7_d5;
            act_r7_d7 <= act_r7_d6;
        end
    end

    // Skewed activations fed into systolic array rows
    wire signed [7:0] array_act_r0 = act_val0;
    wire signed [7:0] act_in_r1    = act_r1_d1;
    wire signed [7:0] act_in_r2    = act_r2_d2;
    wire signed [7:0] act_in_r3    = act_r3_d3;
    wire signed [7:0] act_in_r4    = act_r4_d4;
    wire signed [7:0] act_in_r5    = act_r5_d5;
    wire signed [7:0] act_in_r6    = act_r6_d6;
    wire signed [7:0] act_in_r7    = act_r7_d7;

    // 2. Systolic Array Connections
    wire signed [19:0] array_out_psum0, array_out_psum1, array_out_psum2, array_out_psum3;
    wire signed [19:0] array_out_psum4, array_out_psum5, array_out_psum6, array_out_psum7;

    systolic_array_8x8 u_array (
        .clk(clk),
        .rst_n(rst_n),
        .load_weight_row(load_weight_row),
        
        .in_weight_col0(wbuf_rdata[7:0]),
        .in_weight_col1(wbuf_rdata[15:8]),
        .in_weight_col2(wbuf_rdata[23:16]),
        .in_weight_col3(wbuf_rdata[31:24]),
        .in_weight_col4(wbuf_rdata[39:32]),
        .in_weight_col5(wbuf_rdata[47:40]),
        .in_weight_col6(wbuf_rdata[55:48]),
        .in_weight_col7(wbuf_rdata[63:56]),
        
        .in_act_row0(array_act_r0),
        .in_act_row1(act_in_r1),
        .in_act_row2(act_in_r2),
        .in_act_row3(act_in_r3),
        .in_act_row4(act_in_r4),
        .in_act_row5(act_in_r5),
        .in_act_row6(act_in_r6),
        .in_act_row7(act_in_r7),
        
        .in_psum_col0(20'd0), .in_psum_col1(20'd0), .in_psum_col2(20'd0), .in_psum_col3(20'd0),
        .in_psum_col4(20'd0), .in_psum_col5(20'd0), .in_psum_col6(20'd0), .in_psum_col7(20'd0),
        
        .out_act_row0(), .out_act_row1(), .out_act_row2(), .out_act_row3(),
        .out_act_row4(), .out_act_row5(), .out_act_row6(), .out_act_row7(),
        
        .out_psum_col0(array_out_psum0),
        .out_psum_col1(array_out_psum1),
        .out_psum_col2(array_out_psum2),
        .out_psum_col3(array_out_psum3),
        .out_psum_col4(array_out_psum4),
        .out_psum_col5(array_out_psum5),
        .out_psum_col6(array_out_psum6),
        .out_psum_col7(array_out_psum7)
    );

    // 3. Output Deskewing Register Logic (signed)
    reg signed [19:0] psum_c0_d1, psum_c0_d2, psum_c0_d3, psum_c0_d4, psum_c0_d5, psum_c0_d6, psum_c0_d7;
    reg signed [19:0] psum_c1_d1, psum_c1_d2, psum_c1_d3, psum_c1_d4, psum_c1_d5, psum_c1_d6;
    reg signed [19:0] psum_c2_d1, psum_c2_d2, psum_c2_d3, psum_c2_d4, psum_c2_d5;
    reg signed [19:0] psum_c3_d1, psum_c3_d2, psum_c3_d3, psum_c3_d4;
    reg signed [19:0] psum_c4_d1, psum_c4_d2, psum_c4_d3;
    reg signed [19:0] psum_c5_d1, psum_c5_d2;
    reg signed [19:0] psum_c6_d1;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            psum_c0_d1 <= 20'd0; psum_c0_d2 <= 20'd0; psum_c0_d3 <= 20'd0; psum_c0_d4 <= 20'd0;
            psum_c0_d5 <= 20'd0; psum_c0_d6 <= 20'd0; psum_c0_d7 <= 20'd0;
            
            psum_c1_d1 <= 20'd0; psum_c1_d2 <= 20'd0; psum_c1_d3 <= 20'd0; psum_c1_d4 <= 20'd0;
            psum_c1_d5 <= 20'd0; psum_c1_d6 <= 20'd0;
            
            psum_c2_d1 <= 20'd0; psum_c2_d2 <= 20'd0; psum_c2_d3 <= 20'd0; psum_c2_d4 <= 20'd0;
            psum_c2_d5 <= 20'd0;
            
            psum_c3_d1 <= 20'd0; psum_c3_d2 <= 20'd0; psum_c3_d3 <= 20'd0; psum_c3_d4 <= 20'd0;
            
            psum_c4_d1 <= 20'd0; psum_c4_d2 <= 20'd0; psum_c4_d3 <= 20'd0;
            
            psum_c5_d1 <= 20'd0; psum_c5_d2 <= 20'd0;
            
            psum_c6_d1 <= 20'd0;
        end else begin
            psum_c0_d1 <= array_out_psum0; psum_c0_d2 <= psum_c0_d1; psum_c0_d3 <= psum_c0_d2;
            psum_c0_d4 <= psum_c0_d3;      psum_c0_d5 <= psum_c0_d4; psum_c0_d6 <= psum_c0_d5; psum_c0_d7 <= psum_c0_d6;
            
            psum_c1_d1 <= array_out_psum1; psum_c1_d2 <= psum_c1_d1; psum_c1_d3 <= psum_c1_d2;
            psum_c1_d4 <= psum_c1_d3;      psum_c1_d5 <= psum_c1_d4; psum_c1_d6 <= psum_c1_d5;
            
            psum_c2_d1 <= array_out_psum2; psum_c2_d2 <= psum_c2_d1; psum_c2_d3 <= psum_c2_d2;
            psum_c2_d4 <= psum_c2_d3;      psum_c2_d5 <= psum_c2_d4;
            
            psum_c3_d1 <= array_out_psum3; psum_c3_d2 <= psum_c3_d1; psum_c3_d3 <= psum_c3_d2; psum_c3_d4 <= psum_c3_d3;
            
            psum_c4_d1 <= array_out_psum4; psum_c4_d2 <= psum_c4_d1; psum_c4_d3 <= psum_c4_d2;
            
            psum_c5_d1 <= array_out_psum5; psum_c5_d2 <= psum_c5_d1;
            
            psum_c6_d1 <= array_out_psum6;
        end
    end

    // Deskewed outputs (signed)
    wire signed [19:0] deskew_c0 = psum_c0_d7;
    wire signed [19:0] deskew_c1 = psum_c1_d6;
    wire signed [19:0] deskew_c2 = psum_c2_d5;
    wire signed [19:0] deskew_c3 = psum_c3_d4;
    wire signed [19:0] deskew_c4 = psum_c4_d3;
    wire signed [19:0] deskew_c5 = psum_c5_d2;
    wire signed [19:0] deskew_c6 = psum_c6_d1;
    wire signed [19:0] deskew_c7 = array_out_psum7;

    // 4. Instantiate 8 Parallel ReLU activation units
    wire signed [19:0] relu_c0, relu_c1, relu_c2, relu_c3, relu_c4, relu_c5, relu_c6, relu_c7;
    
    relu u_relu0 (.clk(clk), .rst_n(rst_n), .bypass(bypass_relu), .in_data(deskew_c0), .out_data(relu_c0));
    relu u_relu1 (.clk(clk), .rst_n(rst_n), .bypass(bypass_relu), .in_data(deskew_c1), .out_data(relu_c1));
    relu u_relu2 (.clk(clk), .rst_n(rst_n), .bypass(bypass_relu), .in_data(deskew_c2), .out_data(relu_c2));
    relu u_relu3 (.clk(clk), .rst_n(rst_n), .bypass(bypass_relu), .in_data(deskew_c3), .out_data(relu_c3));
    relu u_relu4 (.clk(clk), .rst_n(rst_n), .bypass(bypass_relu), .in_data(deskew_c4), .out_data(relu_c4));
    relu u_relu5 (.clk(clk), .rst_n(rst_n), .bypass(bypass_relu), .in_data(deskew_c5), .out_data(relu_c5));
    relu u_relu6 (.clk(clk), .rst_n(rst_n), .bypass(bypass_relu), .in_data(deskew_c6), .out_data(relu_c6));
    relu u_relu7 (.clk(clk), .rst_n(rst_n), .bypass(bypass_relu), .in_data(deskew_c7), .out_data(relu_c7));

    // Combine ReLU outputs to a single 160-bit row
    wire [159:0] active_row = {relu_c7, relu_c6, relu_c5, relu_c4, relu_c3, relu_c2, relu_c1, relu_c0};

    // 5. Max Pooling Integration
    reg [159:0] row_buffer_reg;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            row_buffer_reg <= 160'd0;
        end else begin
            if (obuf_we && !obuf_addr[0] && enable_pooling) begin
                row_buffer_reg <= active_row;
            end
        end
    end

    wire [79:0] pooled_row;
    pooling u_pool (
        .clk(clk),
        .rst_n(rst_n),
        .enable(enable_pooling),
        .row_a(row_buffer_reg),
        .row_b(active_row),
        .pooled_out(pooled_row)
    );

    assign obuf_wdata = enable_pooling ? {80'd0, pooled_row} : active_row;
    
    wire       obuf_sel_we   = busy ? (enable_pooling ? (obuf_we && obuf_addr[0]) : obuf_we) : 1'b0;
    wire [5:0] obuf_sel_addr = busy ? (enable_pooling ? {1'b0, obuf_addr[5:1]} : obuf_addr) : ext_obuf_addr;

    // Instantiate Output Buffer V2
    output_buffer_v2 u_out_buf (
        .clk(clk),
        .we(obuf_sel_we),
        .addr(obuf_sel_addr),
        .wdata(obuf_wdata),
        .rdata(ext_obuf_rdata)
    );

    // Instantiate Controller V2
    controller_v2 u_ctrl (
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

endmodule
