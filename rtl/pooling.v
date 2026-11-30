// Max Pooling Unit (2x2) for AI Accelerator
// Computes maximum values in 2x2 spatial windows.
// Processes two rows of the 8x8 feature map in parallel, 
// producing a 4-element pooled output row.

module pooling (
    input  wire         clk,
    input  wire         rst_n,
    input  wire         enable,     // Enable pooling operation
    input  wire [159:0] row_a,      // 8 elements of 20-bit (Row 2i)
    input  wire [159:0] row_b,      // 8 elements of 20-bit (Row 2i+1)
    output reg  [79:0]  pooled_out  // 4 elements of 20-bit (Max Pooled output)
);

    // Helper function to find maximum of two signed 20-bit numbers
    function signed [19:0] max2 (input signed [19:0] a, input signed [19:0] b);
        begin
            max2 = (a > b) ? a : b;
        end
    endfunction

    // Helper function to find maximum of four signed 20-bit numbers
    function signed [19:0] max4 (
        input signed [19:0] a, 
        input signed [19:0] b, 
        input signed [19:0] c, 
        input signed [19:0] d
    );
        begin
            max4 = max2(max2(a, b), max2(c, d));
        end
    endfunction

    // Wire splits for inputs
    wire signed [19:0] a0 = row_a[19:0];
    wire signed [19:0] a1 = row_a[39:20];
    wire signed [19:0] a2 = row_a[59:40];
    wire signed [19:0] a3 = row_a[79:60];
    wire signed [19:0] a4 = row_a[99:80];
    wire signed [19:0] a5 = row_a[119:100];
    wire signed [19:0] a6 = row_a[139:120];
    wire signed [19:0] a7 = row_a[159:140];

    wire signed [19:0] b0 = row_b[19:0];
    wire signed [19:0] b1 = row_b[39:20];
    wire signed [19:0] b2 = row_b[59:40];
    wire signed [19:0] b3 = row_b[79:60];
    wire signed [19:0] b4 = row_b[99:80];
    wire signed [19:0] b5 = row_b[119:100];
    wire signed [19:0] b6 = row_b[139:120];
    wire signed [19:0] b7 = row_b[159:140];

    // Compute max for each 2x2 window
    wire [19:0] win0 = max4(a0, a1, b0, b1);
    wire [19:0] win1 = max4(a2, a3, b2, b3);
    wire [19:0] win2 = max4(a4, a5, b4, b5);
    wire [19:0] win3 = max4(a6, a7, b6, b7);

    // Register outputs to maintain clean pipeline boundary
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            pooled_out <= 80'd0;
        end else begin
            if (enable) begin
                pooled_out <= {win3, win2, win1, win0};
            end else begin
                // If disabled, just pass-through the first 4 elements of row_a as fallback
                pooled_out <= {a3, a2, a1, a0};
            end
        end
    end

endmodule
