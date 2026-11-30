// 8x8 Systolic Array of Processing Elements (PEs)
// Supports signed INT8 arithmetic.

module systolic_array_8x8 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire [7:0]  load_weight_row,  // Load weights for row [0..7]
    
    // Weight inputs per column
    input  wire signed [7:0]  in_weight_col0,
    input  wire signed [7:0]  in_weight_col1,
    input  wire signed [7:0]  in_weight_col2,
    input  wire signed [7:0]  in_weight_col3,
    input  wire signed [7:0]  in_weight_col4,
    input  wire signed [7:0]  in_weight_col5,
    input  wire signed [7:0]  in_weight_col6,
    input  wire signed [7:0]  in_weight_col7,
    
    // Activation inputs per row
    input  wire signed [7:0]  in_act_row0,
    input  wire signed [7:0]  in_act_row1,
    input  wire signed [7:0]  in_act_row2,
    input  wire signed [7:0]  in_act_row3,
    input  wire signed [7:0]  in_act_row4,
    input  wire signed [7:0]  in_act_row5,
    input  wire signed [7:0]  in_act_row6,
    input  wire signed [7:0]  in_act_row7,
    
    // Partial sum inputs from top (typically tied to 0)
    input  wire signed [19:0] in_psum_col0,
    input  wire signed [19:0] in_psum_col1,
    input  wire signed [19:0] in_psum_col2,
    input  wire signed [19:0] in_psum_col3,
    input  wire signed [19:0] in_psum_col4,
    input  wire signed [19:0] in_psum_col5,
    input  wire signed [19:0] in_psum_col6,
    input  wire signed [19:0] in_psum_col7,
    
    // Activation outputs
    output wire signed [7:0]  out_act_row0,
    output wire signed [7:0]  out_act_row1,
    output wire signed [7:0]  out_act_row2,
    output wire signed [7:0]  out_act_row3,
    output wire signed [7:0]  out_act_row4,
    output wire signed [7:0]  out_act_row5,
    output wire signed [7:0]  out_act_row6,
    output wire signed [7:0]  out_act_row7,
    
    // Final partial sum outputs
    output wire signed [19:0] out_psum_col0,
    output wire signed [19:0] out_psum_col1,
    output wire signed [19:0] out_psum_col2,
    output wire signed [19:0] out_psum_col3,
    output wire signed [19:0] out_psum_col4,
    output wire signed [19:0] out_psum_col5,
    output wire signed [19:0] out_psum_col6,
    output wire signed [19:0] out_psum_col7
);

    // Internal signed connections
    wire signed [7:0] act_conn [0:7][0:8];
    wire signed [19:0] psum_conn [0:8][0:7];

    // Connect external boundary inputs
    assign act_conn[0][0] = in_act_row0;
    assign act_conn[1][0] = in_act_row1;
    assign act_conn[2][0] = in_act_row2;
    assign act_conn[3][0] = in_act_row3;
    assign act_conn[4][0] = in_act_row4;
    assign act_conn[5][0] = in_act_row5;
    assign act_conn[6][0] = in_act_row6;
    assign act_conn[7][0] = in_act_row7;

    assign psum_conn[0][0] = in_psum_col0;
    assign psum_conn[0][1] = in_psum_col1;
    assign psum_conn[0][2] = in_psum_col2;
    assign psum_conn[0][3] = in_psum_col3;
    assign psum_conn[0][4] = in_psum_col4;
    assign psum_conn[0][5] = in_psum_col5;
    assign psum_conn[0][6] = in_psum_col6;
    assign psum_conn[0][7] = in_psum_col7;

    // Connect external boundary outputs
    assign out_act_row0 = act_conn[0][8];
    assign out_act_row1 = act_conn[1][8];
    assign out_act_row2 = act_conn[2][8];
    assign out_act_row3 = act_conn[3][8];
    assign out_act_row4 = act_conn[4][8];
    assign out_act_row5 = act_conn[5][8];
    assign out_act_row6 = act_conn[6][8];
    assign out_act_row7 = act_conn[7][8];

    assign out_psum_col0 = psum_conn[8][0];
    assign out_psum_col1 = psum_conn[8][1];
    assign out_psum_col2 = psum_conn[8][2];
    assign out_psum_col3 = psum_conn[8][3];
    assign out_psum_col4 = psum_conn[8][4];
    assign out_psum_col5 = psum_conn[8][5];
    assign out_psum_col6 = psum_conn[8][6];
    assign out_psum_col7 = psum_conn[8][7];

    // Generate 8x8 grid of PEs
    genvar r, c;
    generate
        for (r = 0; r < 8; r = r + 1) begin : gen_row
            for (c = 0; c < 8; c = c + 1) begin : gen_col
                
                wire [7:0] wgt_in = (c == 0) ? in_weight_col0 :
                                    (c == 1) ? in_weight_col1 :
                                    (c == 2) ? in_weight_col2 :
                                    (c == 3) ? in_weight_col3 :
                                    (c == 4) ? in_weight_col4 :
                                    (c == 5) ? in_weight_col5 :
                                    (c == 6) ? in_weight_col6 :
                                               in_weight_col7;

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
