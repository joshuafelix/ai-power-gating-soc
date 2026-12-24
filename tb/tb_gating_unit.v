`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 11:52:33 AM
// Design Name: 
// Module Name: tb_gating_unit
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


module tb_gating_unit;
    reg clk = 0, rst_n = 0;
    reg  [3:0] active = 4'b0000;
    wire [3:0] gate_en;

    gating_unit #(.N(4), .WINDOW(64), .CW(7)) dut (
        .clk(clk), .rst_n(rst_n), .active(active), .gate_en(gate_en));
    always #5 clk = ~clk;
        integer shown = 0;
    always @(posedge clk)
        if (dut.mon.window_done && shown < 3) begin
            $display("t=%0t  window_done=1  act_count=%h", $time, dut.mon.act_count);
            shown = shown + 1;
        end

    initial begin
        #22 rst_n = 1;
        active = 4'b0001;                       // block 0 busy, blocks 1-3 idle
        repeat (64*6) @(posedge clk);
        $display("busy phase: gate_en = %b (expect 1110)", gate_en);

        active = 4'b0000;                       // everything idle
        repeat (64*8) @(posedge clk);
        $display("idle phase: gate_en = %b (expect 1111)", gate_en);

        active = 4'b0001;                       // demand returns on block 0
        @(posedge clk); #1;
        $display("wake:       gate_en = %b (expect 1110)", gate_en);

        repeat (64*2) @(posedge clk);
        $finish;
    end
endmodule
