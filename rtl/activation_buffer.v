// Activation SRAM Buffer (32-bit width, 64-word depth)
// Stores input activations for matrix multiplication.
// Word format: [31:24] = Act3, [23:16] = Act2, [15:8] = Act1, [7:0] = Act0.

module activation_buffer (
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
