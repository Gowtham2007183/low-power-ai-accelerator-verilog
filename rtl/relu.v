// Rectified Linear Unit (ReLU) Activation Module
// Calculates out = max(0, in) for signed 20-bit integers.
// Features a bypass control for linear modes and registered outputs.

module relu (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        bypass,     // Bypass activation function (pass-through)
    input  wire [19:0] in_data,    // 20-bit signed input
    output reg  [19:0] out_data    // 20-bit signed output
);

    // Check if input is negative (MSB is the sign bit in 2's complement)
    wire is_negative = in_data[19];

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            out_data <= 20'd0;
        end else begin
            if (bypass) begin
                out_data <= in_data;
            end else begin
                out_data <= is_negative ? 20'd0 : in_data;
            end
        end
    end

endmodule
