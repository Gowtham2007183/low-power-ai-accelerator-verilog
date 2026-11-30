// V2 SRAM Buffers for the 8x8 AI Accelerator
// Implements Weight, Activation, and Output buffers.

// 1. Weight Buffer V2 (64-bit width, 64-word depth)
// Packs 8 weights per row: [63:56]=Col7, [55:48]=Col6, ..., [7:0]=Col0.
module weight_buffer_v2 (
    input  wire        clk,
    input  wire        we,
    input  wire [5:0]  addr,
    input  wire [63:0] wdata,
    output reg  [63:0] rdata
);
    reg [63:0] mem [0:63];
    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= wdata;
        end
        rdata <= mem[addr];
    end
endmodule

// 2. Activation Buffer V2 (64-bit width, 64-word depth)
// Packs 8 activations per row: [63:56]=Act7, [55:48]=Act6, ..., [7:0]=Act0.
module activation_buffer_v2 (
    input  wire        clk,
    input  wire        we,
    input  wire [5:0]  addr,
    input  wire [63:0] wdata,
    output reg  [63:0] rdata
);
    reg [63:0] mem [0:63];
    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= wdata;
        end
        rdata <= mem[addr];
    end
endmodule

// 3. Output Buffer V2 (160-bit width, 64-word depth)
// Packs 8 elements of 20-bit: [159:140]=Col7, ..., [19:0]=Col0.
module output_buffer_v2 (
    input  wire         clk,
    input  wire         we,
    input  wire [5:0]   addr,
    input  wire [159:0] wdata,
    output reg  [159:0] rdata
);
    reg [159:0] mem [0:63];
    always @(posedge clk) begin
        if (we) begin
            mem[addr] <= wdata;
        end
        rdata <= mem[addr];
    end
endmodule
