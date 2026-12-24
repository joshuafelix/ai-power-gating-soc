`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 10:50:11 AM
// Design Name: 
// Module Name: tb_gate_ctrl
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module tb_gate_ctrl;
    reg clk = 0, rst_n = 0, win_valid = 0;
    reg [7:0] win_act = 0;
    reg wake = 0;
    wire gate_en;
    integer errors = 0;

    gate_ctrl dut(.clk(clk), .rst_n(rst_n), .win_valid(win_valid),
                  .win_act(win_act), .gate_en(gate_en), .wake(wake));
    always #5 clk = ~clk;

    task send(input [7:0] v, input exp);
    begin
        @(negedge clk); win_act = v; win_valid = 1;
        @(negedge clk); win_valid = 0;
        repeat (4) @(posedge clk);
        if (gate_en !== exp) begin
            errors = errors + 1;
            $display("FAIL: v=%0d gate_en=%b expected %b", v, gate_en, exp);
        end else
            $display("ok:   v=%0d gate_en=%b", v, gate_en);
    end
    endtask

    initial begin
        #22 rst_n = 1;
        send(0,  0);   // warm-up: not enough windows yet
        send(0,  0);
        send(0,  0);
        send(9,  1);   // score 472*9 = 4248 <= 4427 -> gate
        send(10, 0);   // score 9 + 4720 = 4729 > 4427 -> no gate
        send(0,  1);   // windows (0,9,10,0): score 262 -> gate
        send(100,0);   // busy window -> no gate
        send(0,  1);
        send(0,  1);
        send(0,  0);   // oldest window (100) still has weight 144 -> 14400 -> no gate
        send(0,  1);
                // wake test: gate_en is 1 here, demand arrives -> must drop to 0
        @(negedge clk); wake = 1;
        @(negedge clk); wake = 0;
        if (gate_en !== 1'b0) begin
            errors = errors + 1;
            $display("FAIL: wake did not clear gate_en");
        end else
            $display("ok:   wake cleared gate_en");
        if (errors == 0) $display("ALL TESTS PASSED");
        else             $display("%0d TEST(S) FAILED", errors);
        $finish;
    end
endmodule
