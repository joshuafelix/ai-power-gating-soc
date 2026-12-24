`timescale 1ns / 1ps
// Shared serial gating controller.
// Score per block (same integer model as before):
//   score = 472*a(t) + 1*a(t-1) + 28*a(t-2) + 144*a(t-3);  gate if score <= THRESH
// 472 = 512-32-8, 28 = 32-4, 144 = 128+16  (shift-add, no DSP)
// Needs N*7 < WINDOW cycles to finish a pass (4*7 = 28 < 64).
(* use_dsp = "no" *)
module gate_ctrl_shared #(
    parameter integer N      = 4,
    parameter integer WINDOW = 64,      // keep a power of two (division becomes a shift)
    parameter integer CW     = 7,
    parameter [17:0]  THRESH = 18'd4427
)(
    input  wire             clk,
    input  wire             rst_n,
    input  wire             win_valid,   // 1-cycle pulse: new window values are ready
    input  wire [N*CW-1:0]  act_count,   // per-block active cycles in the last window
    input  wire [N-1:0]     active,      // per-block demand (wake)
    output reg  [N-1:0]     gate_en      // 1 = block is power-gated
);
    localparam integer IW = (N > 1) ? $clog2(N) : 1;

    // History rings: the head slot always belongs to the block being processed.
    reg [8*N-1:0] r1, r2, r3;            // a(t-1), a(t-2), a(t-3)
    wire [7:0] h1 = r1[7:0];
    wire [7:0] h2 = r2[7:0];
    wire [7:0] h3 = r3[7:0];

    reg          busy;
    reg  [2:0]   step;
    reg  [IW-1:0] idx;
    reg  [1:0]   prior;                  // completed windows, saturates at 3
    reg  [N-1:0] touched;                // demand seen since this block's decision started
    reg  [CW-1:0] cnt_r;
    reg  [7:0]   a_r;
    reg  [17:0]  acc;

    wire [CW-1:0] cnt_sel = act_count[idx*CW +: CW];

    // same scaling as before: CPU% x8, clipped to 0..255
    wire [16:0] scaled = (cnt_r * 800) / WINDOW;
    wire [7:0]  a_new  = (scaled > 255) ? 8'd255 : scaled[7:0];

    wire [17:0] a18  = {10'd0, a_r};
    wire [17:0] h118 = {10'd0, h1};
    wire [17:0] h218 = {10'd0, h2};
    wire [17:0] h318 = {10'd0, h3};

    integer i;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            r1 <= 0; r2 <= 0; r3 <= 0;
            busy <= 1'b0; step <= 3'd0; idx <= 0; prior <= 2'd0;
            touched <= 0; cnt_r <= 0; a_r <= 8'd0; acc <= 18'd0;
            gate_en <= 0;
        end else begin
            if (!busy) begin
                if (win_valid) begin busy <= 1'b1; step <= 3'd0; idx <= 0; end
            end else begin
                case (step)
                    3'd0: begin                       // fetch this block's count
                        cnt_r <= cnt_sel;
                        touched[idx] <= 1'b0;
                        step <= 3'd1;
                    end
                    3'd1: begin a_r <= a_new; step <= 3'd2; end        // scale
                    3'd2: begin acc <= (a18 << 9) - (a18 << 5) - (a18 << 3); step <= 3'd3; end // 472*a(t)
                    3'd3: begin acc <= acc + (h218 << 5) - (h218 << 2);      step <= 3'd4; end // +28*a(t-2)
                    3'd4: begin acc <= acc + (h318 << 7) + (h318 << 4);      step <= 3'd5; end // +144*a(t-3)
                    3'd5: begin acc <= acc + h118;                           step <= 3'd6; end // +1*a(t-1)
                    3'd6: begin                                               // decide and commit
                        gate_en[idx] <= gate_en[idx] || ((prior == 2'd3) && (acc <= THRESH) && !touched[idx]);
                        r1 <= {a_r, r1[8*N-1:8]};     // rotate rings: head moves to next block
                        r2 <= {h1,  r2[8*N-1:8]};
                        r3 <= {h2,  r3[8*N-1:8]};
                        step <= 3'd0;
                        if (idx == N-1) begin
                            busy <= 1'b0; idx <= 0;
                            if (prior != 2'd3) prior <= prior + 2'd1;
                        end else begin
                            idx <= idx + 1'b1;
                        end
                    end
                    default: step <= 3'd0;
                endcase
            end

            // wake: demand overrides everything immediately (last assignment wins)
            for (i = 0; i < N; i = i + 1)
                if (active[i]) begin
                    gate_en[i] <= 1'b0;
                    touched[i] <= 1'b1;
                end
        end
    end
endmodule