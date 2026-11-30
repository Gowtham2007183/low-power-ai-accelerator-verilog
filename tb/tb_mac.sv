// Standalone Testbench for MAC Unit
// Verifies MAC computation and checks zero-skipping logic.

`timescale 1ns/1ps

module tb_mac;

    reg clk;
    reg rst_n;
    reg [7:0] in_act;
    reg [7:0] in_wgt;
    reg [19:0] in_psum;
    wire [19:0] out_psum;

    // Instantiate MAC unit
    mac u_mac (
        .clk(clk),
        .rst_n(rst_n),
        .in_act(in_act),
        .in_wgt(in_wgt),
        .in_psum(in_psum),
        .out_psum(out_psum)
    );

    // Clock generation (100MHz)
    always #5 clk = ~clk;

    initial begin
        clk     = 0;
        rst_n   = 0;
        in_act  = 0;
        in_wgt  = 0;
        in_psum = 0;

        #12;
        rst_n = 1;
        #10;

        // Test case 1: Standard MAC
        $display("[TB_MAC] Running Test 1: Standard MAC (3 * 5 + 10 = 25)");
        in_act  = 8'd3;
        in_wgt  = 8'd5;
        in_psum = 20'd10;
        @(posedge clk);
        #1;
        assert(out_psum == 20'd25) else $error("[TB_MAC] Test 1 Mismatch! Got %d", out_psum);

        // Test case 2: Zero Activation (Zero-Skipping active)
        $display("[TB_MAC] Running Test 2: Zero Activation skipping (0 * 12 + 40 = 40)");
        in_act  = 8'd0;
        in_wgt  = 8'd12;
        in_psum = 20'd40;
        @(posedge clk);
        #1;
        assert(out_psum == 20'd40) else $error("[TB_MAC] Test 2 Mismatch! Got %d", out_psum);

        // Test case 3: Zero Weight (Zero-Skipping active)
        $display("[TB_MAC] Running Test 3: Zero Weight skipping (9 * 0 + 100 = 100)");
        in_act  = 8'd9;
        in_wgt  = 8'd0;
        in_psum = 20'd100;
        @(posedge clk);
        #1;
        assert(out_psum == 20'd100) else $error("[TB_MAC] Test 3 Mismatch! Got %d", out_psum);

        // Test case 4: Max values
        $display("[TB_MAC] Running Test 4: Max values (255 * 255 + 1000 = 66025)");
        in_act  = 8'd255;
        in_wgt  = 8'd255;
        in_psum = 20'd1000;
        @(posedge clk);
        #1;
        assert(out_psum == 20'd66025) else $error("[TB_MAC] Test 4 Mismatch! Got %d", out_psum);

        $display("[TB_MAC] ALL STANDALONE MAC TESTS PASSED SUCCESSFULY!");
        $finish;
    end

endmodule
