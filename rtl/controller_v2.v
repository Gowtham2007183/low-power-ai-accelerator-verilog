// Control Unit FSM for the 8x8 AI Accelerator
// Manages loading weights, streaming activations, and deskewing outputs.

module controller_v2 (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        start,
    input  wire [5:0]  num_inputs,       // Number of input rows/vectors
    
    // Weight buffer control
    output reg  [5:0]  wbuf_addr,
    
    // Activation buffer control
    output reg  [5:0]  abuf_addr,
    output reg         abuf_rd_en,
    
    // Systolic array control
    output reg  [7:0]  load_weight_row,  // Load weights for row [0..7]
    
    // Output buffer control
    output reg         obuf_we,
    output reg  [5:0]  obuf_addr,
    
    // Status flags
    output reg         busy,
    output reg         done
);

    // State definitions
    localparam STATE_IDLE         = 3'd0;
    localparam STATE_LOAD_WEIGHTS = 3'd1;
    localparam STATE_COMPUTE      = 3'd2;
    localparam STATE_DONE         = 3'd3;

    reg [2:0] state;
    reg [7:0] cycle_cnt;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state           <= STATE_IDLE;
            cycle_cnt       <= 8'd0;
            wbuf_addr       <= 6'd0;
            abuf_addr       <= 6'd0;
            abuf_rd_en      <= 1'b0;
            load_weight_row <= 8'b00000000;
            obuf_we         <= 1'b0;
            obuf_addr       <= 6'd0;
            busy            <= 1'b0;
            done            <= 1'b0;
        end else begin
            case (state)
                STATE_IDLE: begin
                    done <= 1'b0;
                    if (start) begin
                        state     <= STATE_LOAD_WEIGHTS;
                        cycle_cnt <= 8'd0;
                        wbuf_addr <= 6'd0;
                        busy      <= 1'b1;
                    end else begin
                        busy <= 1'b0;
                    end
                end

                STATE_LOAD_WEIGHTS: begin
                    // We need 8 cycles to load the 8 rows of weights
                    if (cycle_cnt < 8'd8) begin
                        load_weight_row <= 8'b00000001 << cycle_cnt;
                        wbuf_addr       <= cycle_cnt[5:0] + 6'd1; // Pre-fetch next row
                        cycle_cnt       <= cycle_cnt + 8'd1;
                    end else begin
                        load_weight_row <= 8'b00000000;
                        state           <= STATE_COMPUTE;
                        cycle_cnt       <= 8'd0;
                        abuf_addr       <= 6'd0;
                        abuf_rd_en      <= 1'b1;
                    end
                end

                STATE_COMPUTE: begin
                    cycle_cnt <= cycle_cnt + 8'd1;

                    // 1. Activation Buffer Address Control
                    if (cycle_cnt < num_inputs - 1) begin
                        abuf_addr  <= abuf_addr + 6'd1;
                        abuf_rd_en <= 1'b1;
                    end else begin
                        abuf_rd_en <= 1'b0;
                    end

                    // 2. Output Buffer Write Control
                    // For an 8x8 array with memory read latency, the first deskewed 
                    // result is ready at cycle 16. The last is ready at cycle (num_inputs + 15).
                    if (cycle_cnt >= 8'd16 && cycle_cnt <= (num_inputs + 8'd15)) begin
                        obuf_we   <= 1'b1;
                        obuf_addr <= cycle_cnt[5:0] - 6'd16;
                    end else begin
                        obuf_we   <= 1'b0;
                    end

                    // 3. State transition check
                    if (cycle_cnt == (num_inputs + 8'd15)) begin
                        state     <= STATE_DONE;
                        cycle_cnt <= 8'd0;
                    end
                end

                STATE_DONE: begin
                    done  <= 1'b1;
                    busy  <= 1'b0;
                    state <= STATE_IDLE;
                end

                default: state <= STATE_IDLE;
            endcase
        end
    end

endmodule
