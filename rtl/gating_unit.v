`timescale 1ns / 1ps
module gating_unit #(
    parameter N      = 4,
    parameter WINDOW = 64,
    parameter CW     = 7
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire [N-1:0]     active,       // demand/request per block
    output wire [N-1:0]     gate_en,      // 1 = block is power-gated
    output wire             window_done,
    output wire [N*CW-1:0]  act_count,
    output wire [N*CW-1:0]  idle_run
);
    activity_monitor #(.N(N), .WINDOW(WINDOW), .CW(CW)) mon (
        .clk(clk), .rst_n(rst_n), .active(active),
        .window_done(window_done), .act_count(act_count), .idle_run(idle_run)
    );

    gate_ctrl_shared #(.N(N), .WINDOW(WINDOW), .CW(CW)) ctrl (
        .clk(clk), .rst_n(rst_n),
        .win_valid(window_done),
        .act_count(act_count),
        .active(active),
        .gate_en(gate_en)
    );
endmodule