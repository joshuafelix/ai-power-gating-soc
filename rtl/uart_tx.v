`timescale 1ns / 1ps
module uart_tx #(parameter CLKS_PER_BIT = 16)(
    input         clk, rst_n, sel, we,
    input  [3:0]  addr,
    input  [31:0] wdata,
    output [31:0] rdata,
    output        busy_o, 
    output reg    txd
);
    reg [9:0]  shreg;
    reg [3:0]  bitcnt;
    reg [15:0] baudcnt;
    reg        busy;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            txd <= 1; busy <= 0; bitcnt <= 0; baudcnt <= 0; shreg <= 10'h3FF;
        end else if (sel && we && addr[3:2] == 2'd0 && !busy) begin
            shreg <= {1'b1, wdata[7:0], 1'b0};
            busy <= 1; bitcnt <= 0; baudcnt <= 0;
        end else if (busy) begin
            if (baudcnt == CLKS_PER_BIT - 1) begin
                baudcnt <= 0;
                txd   <= shreg[0];
                shreg <= {1'b1, shreg[9:1]};
                bitcnt <= bitcnt + 1;
                if (bitcnt == 9) busy <= 0;
            end else baudcnt <= baudcnt + 1;
        end
    end
    assign rdata = {31'b0, busy};
    assign busy_o = busy;
endmodule