// Refactored Processing Element (PE)
// Supports signed 8-bit activations/weights and signed 20-bit partial sums.

module pe (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        load_weight,
    input  wire signed [7:0]  in_weight,
    input  wire signed [7:0]  in_act,
    input  wire signed [19:0] in_psum,
    output reg  signed [7:0]  out_act,
    output wire signed [19:0] out_psum
);

    reg signed [7:0] weight;

    // Load weight during configuration phase
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            weight  <= 8'd0;
            out_act <= 8'd0;
        end else begin
            if (load_weight) begin
                weight <= in_weight;
            end
            out_act <= in_act;
        end
    end

    // Instantiate Standalone MAC Unit
    mac u_mac (
        .clk(clk),
        .rst_n(rst_n),
        .in_act(in_act),
        .in_wgt(weight),
        .in_psum(in_psum),
        .out_psum(out_psum)
    );

endmodule
