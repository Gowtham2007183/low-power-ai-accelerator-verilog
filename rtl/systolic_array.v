// 4x4 Systolic Array of Processing Elements (PEs)
// Features weight-stationary dataflow.

module systolic_array (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [3:0]  load_weight_row,  // Load weights for row [0..3]
    
    // Weight inputs per column (used during weight load phase)
    input  wire [7:0]  in_weight_col0,
    input  wire [7:0]  in_weight_col1,
    input  wire [7:0]  in_weight_col2,
    input  wire [7:0]  in_weight_col3,
    
    // Activation inputs per row
    input  wire [7:0]  in_act_row0,
    input  wire [7:0]  in_act_row1,
    input  wire [7:0]  in_act_row2,
    input  wire [7:0]  in_act_row3,
    
    // Partial sum inputs from top (typically tied to 0)
    input  wire [19:0] in_psum_col0,
    input  wire [19:0] in_psum_col1,
    input  wire [19:0] in_psum_col2,
    input  wire [19:0] in_psum_col3,
    
    // Activation outputs (pass-through from the right edge)
    output wire [7:0]  out_act_row0,
    output wire [7:0]  out_act_row1,
    output wire [7:0]  out_act_row2,
    output wire [7:0]  out_act_row3,
    
    // Final partial sum outputs (from the bottom edge)
    output wire [19:0] out_psum_col0,
    output wire [19:0] out_psum_col1,
    output wire [19:0] out_psum_col2,
    output wire [19:0] out_psum_col3
);

    // Internal connections between PEs
    // act_conn[r][c] holds the activation output from PE(r,c-1) to PE(r,c)
    // act_conn[r][0] is the input to PE(r,0)
    // act_conn[r][4] is the output from PE(r,3)
    wire [7:0] act_conn [0:3][0:4];
    
    // psum_conn[r][c] holds the partial sum from PE(r-1,c) to PE(r,c)
    // psum_conn[0][c] is the input to PE(0,c)
    // psum_conn[4][c] is the output from PE(3,c)
    wire [19:0] psum_conn [0:4][0:3];

    // Connect external boundary inputs
    assign act_conn[0][0] = in_act_row0;
    assign act_conn[1][0] = in_act_row1;
    assign act_conn[2][0] = in_act_row2;
    assign act_conn[3][0] = in_act_row3;

    assign psum_conn[0][0] = in_psum_col0;
    assign psum_conn[0][1] = in_psum_col1;
    assign psum_conn[0][2] = in_psum_col2;
    assign psum_conn[0][3] = in_psum_col3;

    // Connect external boundary outputs
    assign out_act_row0 = act_conn[0][4];
    assign out_act_row1 = act_conn[1][4];
    assign out_act_row2 = act_conn[2][4];
    assign out_act_row3 = act_conn[3][4];

    assign out_psum_col0 = psum_conn[4][0];
    assign out_psum_col1 = psum_conn[4][1];
    assign out_psum_col2 = psum_conn[4][2];
    assign out_psum_col3 = psum_conn[4][3];

    // Generate 4x4 grid of PEs
    genvar r, c;
    generate
        for (r = 0; r < 4; r = r + 1) begin : gen_row
            for (c = 0; c < 4; c = c + 1) begin : gen_col
                
                // Route weight input to column
                wire [7:0] wgt_in = (c == 0) ? in_weight_col0 :
                                    (c == 1) ? in_weight_col1 :
                                    (c == 2) ? in_weight_col2 :
                                               in_weight_col3;

                pe u_pe (
                    .clk(clk),
                    .rst_n(rst_n),
                    .load_weight(load_weight_row[r]),
                    .in_weight(wgt_in),
                    .in_act(act_conn[r][c]),
                    .in_psum(psum_conn[r][c]),
                    .out_act(act_conn[r][c+1]),
                    .out_psum(psum_conn[r+1][c])
                );
            end
        end
    endgenerate

endmodule
