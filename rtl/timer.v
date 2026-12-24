`timescale 1ns / 1ps

module timer(
    input         clk, rst_n, sel, we,
    input  [3:0]  addr,
    input  [31:0] wdata,
    output [31:0] rdata,
    output        busy        
);
    reg en;
    reg [31:0] cnt;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin en <= 0; cnt <= 0; end
        else begin
            if (sel && we && addr[3:2] == 2'd0) en <= wdata[0];
            if (sel && we && addr[3:2] == 2'd1) cnt <= 0;
            else if (en) cnt <= cnt + 1;
        end
    end
    assign rdata = (addr[3:2] == 2'd0) ? {31'b0, en} : cnt;
        assign busy = en;
endmodule