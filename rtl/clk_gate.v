`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 08:31:04 PM
// Design Name: 
// Module Name: clk_gate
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


module clk_gate (
    input  wire clk,
    input  wire en,      // 1 = clock runs, 0 = clock stopped
    output wire gclk
);
    reg en_latch;
    initial en_latch = 1'b1;

    always @(clk or en)
        if (!clk) en_latch = en;      // latch is transparent while clk is low

    assign gclk = clk & en_latch;
endmodule
