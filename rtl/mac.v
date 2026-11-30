// Standalone MAC (Multiply-Accumulate) Unit with Zero-Skipping Logic
// Configured for signed 8-bit operands (INT8) and signed 20-bit accumulator.

module mac (
    input  wire        clk,
    input  wire        rst_n,
    input  wire signed [7:0]  in_act,
    input  wire signed [7:0]  in_wgt,
    input  wire signed [19:0] in_psum,
    output reg  signed [19:0] out_psum
);

    // Low-power zero-skipping check
    wire skip_mult = (in_act == 8'd0) || (in_wgt == 8'd0);
    
    // Gated operands (must remain signed)
    wire signed [7:0] gated_act = skip_mult ? 8'd0 : in_act;
    wire signed [7:0] gated_wgt = skip_mult ? 8'd0 : in_wgt;
    
    // Signed multiplication
    wire signed [15:0] product = gated_act * gated_wgt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_psum <= 20'd0;
        end else begin
            out_psum <= in_psum + product;
        end
    end

endmodule
