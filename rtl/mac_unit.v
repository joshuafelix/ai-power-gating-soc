`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 11:30:05 AM
// Design Name: 
// Module Name: mac_unit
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


module mac_unit(
    input         clk, rst_n, sel, we,
    input  [3:0]  addr,
    input  [31:0] wdata,
    output reg [31:0] rdata
);
    reg [15:0] a, b;
    reg [31:0] acc;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin a <= 0; b <= 0; acc <= 0; end
        else if (sel && we) begin
            case (addr[3:2])
                2'd0: a <= wdata[15:0];
                2'd1: b <= wdata[15:0];
                2'd2: begin
                    if (wdata[0]) acc <= acc + a * b;
                    else if (wdata[1]) acc <= 0;
                end
            endcase
        end
    end
    always @(*) begin
        case (addr[3:2])
            2'd0: rdata = {16'b0, a};
            2'd1: rdata = {16'b0, b};
            2'd3: rdata = acc;
            default: rdata = 32'b0;
        endcase
    end
endmodule