`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/01/2026 01:22:05 PM
// Design Name: 
// Module Name: activity_monitor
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


module activity_monitor #(parameter N = 4, WINDOW = 64, CW = 7)(
    input              clk, rst_n,
    input  [N-1:0]     active,       // 1 = block used this cycle
    output reg         window_done,  // pulses when a window ends
    output [N*CW-1:0]  act_count,    // active cycles in last window (per block)
    output [N*CW-1:0]  idle_run      // kept for port compatibility, tied to 0 (idle counters removed in Phase 6)
);
    reg [CW-1:0] win_cnt;
    wire win_end = (win_cnt == WINDOW-1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin win_cnt <= 0; window_done <= 0; end
        else begin
            window_done <= win_end;
            win_cnt     <= win_end ? 0 : win_cnt + 1;
        end
    end

    genvar g;
    generate
        for (g = 0; g < N; g = g + 1) begin : blk
            reg [CW-1:0] cnt, last;
            always @(posedge clk or negedge rst_n) begin
                if (!rst_n) begin cnt <= 0; last <= 0; end
                else begin
                    if (win_end) begin last <= cnt + active[g]; cnt <= 0; end
                    else if (active[g]) cnt <= cnt + 1;
                end
            end
            assign act_count[g*CW +: CW] = last;
            assign idle_run [g*CW +: CW] = {CW{1'b0}};
        end
    endgenerate
endmodule