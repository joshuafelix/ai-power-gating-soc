`timescale 1ns / 1ps

module sram #(parameter AW = 8)(
    input         clk, sel, we,
    input  [AW-1:0] addr,
    input  [31:0] wdata,
    output [31:0] rdata
);
    reg [31:0] mem [0:(1<<AW)-1];
    always @(posedge clk) if (sel && we) mem[addr] <= wdata;
    assign rdata = mem[addr];
endmodule