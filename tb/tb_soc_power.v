`timescale 1ns / 1ps
`define STATS      // uncomment for BEHAVIORAL runs only (uses dut.* internals)
//`define BASELINE   // uncomment when the DUT is the baseline soctop (no monitor outputs)

module tb_soc_power;
    parameter SCEN = 2;   // 0 = busy, 1 = mixed, 2 = mostly idle

    reg clk = 0, rst_n = 0;
    reg m_we = 0, m_re = 0;
    reg [31:0] m_addr = 0, m_wdata = 0;
    wire [31:0] m_rdata;
    wire uart_txd;
    reg [31:0] rd;
    integer errors = 0;

    wire window_done;
    wire [27:0] act_count, idle_run;
`ifdef BASELINE
    soctop_base dut (.clk(clk), .rst_n(rst_n), .m_we(m_we), .m_re(m_re),
                     .m_addr(m_addr), .m_wdata(m_wdata), .m_rdata(m_rdata),
                     .uart_txd(uart_txd), .window_done(window_done),
                     .act_count(act_count), .idle_run(idle_run));
`else
    soctop      dut (.clk(clk), .rst_n(rst_n), .m_we(m_we), .m_re(m_re),
                     .m_addr(m_addr), .m_wdata(m_wdata), .m_rdata(m_rdata),
                     .uart_txd(uart_txd), .window_done(window_done),
                     .act_count(act_count), .idle_run(idle_run));
`endif

    always #5 clk = ~clk;

`ifdef STATS
    // count sleep entries per block (0 -> 1 transitions of gate_en)
    reg [3:0] ge_d = 0;
    integer entries [0:3];
    integer k;
    initial for (k = 0; k < 4; k = k + 1) entries[k] = 0;
    always @(posedge clk) begin
        ge_d <= dut.gate_en;
        for (k = 0; k < 4; k = k + 1)
            if (dut.gate_en[k] & ~ge_d[k]) entries[k] = entries[k] + 1;
    end
`endif

    task bus_write(input [31:0] a, input [31:0] d);
    begin
        @(negedge clk); m_addr = a; m_wdata = d; m_we = 1;
        @(negedge clk); m_we = 0;
    end
    endtask

    task bus_read(input [31:0] a, output [31:0] d);
    begin
        @(negedge clk); m_addr = a; m_re = 1;
        @(negedge clk); d = m_rdata; m_re = 0;
    end
    endtask

    // n rounds of SRAM write/read (checked) + MAC write/read (activity only)
    task work(input integer n);
        integer j;
    begin
        for (j = 0; j < n; j = j + 1) begin
            bus_write(32'h0000_0000 + (j % 16) * 4, 32'hA5A50000 + j);
            bus_read (32'h0000_0000 + (j % 16) * 4, rd);
            if (rd !== 32'hA5A50000 + j) errors = errors + 1;
            bus_write(32'h0000_1000, j);
            bus_read (32'h0000_1000, rd);
        end
    end
    endtask

    task idle(input integer n);
    begin
        repeat (n) @(posedge clk);
    end
    endtask

    initial begin
        #22 rst_n = 1;
        repeat (3) @(posedge clk);

        case (SCEN)
            0: work(1024);                                   // ~8200 cycles, always busy
            1: repeat (7) begin work(16); idle(1000); end    // ~7900 cycles, bursts
            2: repeat (4) begin work(4);  idle(2000); end    // ~8100 cycles, mostly idle
        endcase
        idle(20);

        $display("SCEN=%0d  errors=%0d", SCEN, errors);
`ifdef STATS
        $display("gated cycles: SRAM=%0d MAC=%0d TIMER=%0d UART=%0d of %0d total",
                 dut.gated_cycles[0], dut.gated_cycles[1],
                 dut.gated_cycles[2], dut.gated_cycles[3], dut.total_cycles);
        $display("sleep entries: SRAM=%0d MAC=%0d TIMER=%0d UART=%0d",
                 entries[0], entries[1], entries[2], entries[3]);
`endif
        if (errors == 0) $display("POWER TB PASSED");
        else             $display("%0d ERROR(S)", errors);
        $finish;
    end
endmodule