`timescale 1ns / 1ps
module gate_ctrl #(
    parameter [17:0] THRESH = 18'd4427,
    parameter integer W0 = 144,
    parameter integer W1 = 28,
    parameter integer W2 = 1,
    parameter integer W3 = 472
)(
    input  wire       clk,
    input  wire       rst_n,
    input  wire       win_valid,   // one-cycle pulse when a new window value is ready
    input  wire [7:0] win_act,     // window activity (CPU% x 8 scale, 0..255)
    input  wire       wake,        // demand arrived: cancel gating immediately
    output reg        gate_en      // 1 = power-gate the block
);
    reg [7:0]  x0, x1, x2, x3;     // x3 is the newest window
    reg [2:0]  filled;

    // pipeline: S1 products -> S2 sum -> S3 compare
    reg        v1, v2, v3;         // stage valid flags
    reg        f1, f2, f3;         // "history full" flag travelling with the data
    reg [17:0] p0, p1, p2, p3;
    reg [17:0] sum;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            x0 <= 0; x1 <= 0; x2 <= 0; x3 <= 0;
            filled <= 0;
            v1 <= 0; v2 <= 0; v3 <= 0;
            f1 <= 0; f2 <= 0; f3 <= 0;
            p0 <= 0; p1 <= 0; p2 <= 0; p3 <= 0;
            sum <= 0;
            gate_en <= 1'b0;
        end else begin
            // S0: shift the history on a new window
            v1 <= win_valid;
            f1 <= (filled >= 3'd3);
            if (win_valid) begin
                x0 <= x1;  x1 <= x2;  x2 <= x3;  x3 <= win_act;
                if (filled < 3'd4) filled <= filled + 3'd1;
            end

            // S1: weighted products (x regs now hold the new window set)
            v2 <= v1;
            f2 <= f1;
            p0 <= W0 * x0;
            p1 <= W1 * x1;
            p2 <= W2 * x2;
            p3 <= W3 * x3;

            // S2: sum
            v3 <= v2;
            f3 <= f2;
            sum <= p0 + p1 + p2 + p3;

            // S3: compare and decide
            if (v3) gate_en <= f3 && (sum <= THRESH);

            // wake overrides everything and kills any decision still in flight
            if (wake) begin
                gate_en <= 1'b0;
                v1 <= 1'b0; v2 <= 1'b0; v3 <= 1'b0;
            end
        end
    end
endmodule       