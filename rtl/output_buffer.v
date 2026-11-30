// Output SRAM Buffer (80-bit width, 64-word depth)
// Stores deskewed 20-bit partial sums from the 4 columns of the systolic array.
// Word format: [79:60] = Col3, [59:40] = Col2, [39:20] = Col1, [19:0] = Col0.

module output_buffer (
    input  wire        clk,
    input  wire        we,         // Write enable from controller
    input  wire [5:0]  addr,       // Read/Write address
    input  wire [79:0] wdata,      // Write data (80-bit deskewed outputs)
    output reg  [79:0] rdata       // Read data
);

    reg [79:0] mem [0:63];

    // Read/Write memory logic
    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= wdata;
        end
        rdata <= mem[addr];
    end

endmodule
