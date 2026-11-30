// Weight SRAM Buffer (32-bit width, 64-word depth)
// Stores weights for loading into the systolic array.
// Word format: [31:24] = Col3, [23:16] = Col2, [15:8] = Col1, [7:0] = Col0.

module weight_buffer (
    input  wire        clk,
    input  wire        we,         // Write enable from external interface
    input  wire [5:0]  addr,       // Read/Write address
    input  wire [31:0] wdata,      // Write data
    output reg  [31:0] rdata       // Read data
);

    reg [31:0] mem [0:63];

    // Read/Write memory logic
    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= wdata;
        end
        rdata <= mem[addr];
    end

endmodule
