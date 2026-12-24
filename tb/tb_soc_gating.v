`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/04/2026 08:38:21 PM
// Design Name: 
// Module Name: tb_soc_gating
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


module tb_soc_gating;
    reg clk = 0, rst_n = 0;
    reg m_we = 0, m_re = 0;
    reg [31:0] m_addr = 0, m_wdata = 0;
    wire [31:0] m_rdata;
    wire uart_txd, window_done;
    wire [27:0] act_count, idle_run;
    reg [31:0] rd;
    integer errors = 0;

    soctop dut (.clk(clk), .rst_n(rst_n), .m_we(m_we), .m_re(m_re),
                .m_addr(m_addr), .m_wdata(m_wdata), .m_rdata(m_rdata),
                .uart_txd(uart_txd), .window_done(window_done),
                .act_count(act_count), .idle_run(idle_run));

    always #5 clk = ~clk;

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

    initial begin
        #22 rst_n = 1;
        repeat (3) @(posedge clk);

        bus_write(32'h0000_0000, 32'hdeadbeef);
        bus_read (32'h0000_0000, rd);
        $display("before idle: SRAM[0] = %h  gate_en = %b", rd, dut.gate_en);
        if (rd !== 32'hdeadbeef) errors = errors + 1;

        repeat (64*8) @(posedge clk);          // 8 idle windows
        $display("after idle : gate_en = %b  (expect 1111 if timer/UART are not busy)", dut.gate_en);

        bus_read (32'h0000_0000, rd);          // demand returns on SRAM
        $display("after wake : SRAM[0] = %h  gate_en = %b  (expect data deadbeef, bit 0 = 0)", rd, dut.gate_en);
        if (rd !== 32'hdeadbeef) errors = errors + 1;
        if (dut.gate_en[0] !== 1'b0) errors = errors + 1;

        repeat (64*8) @(posedge clk);
        $display("gated cycles: SRAM=%0d MAC=%0d TIMER=%0d UART=%0d of %0d total",
                 dut.gated_cycles[0], dut.gated_cycles[1],
                 dut.gated_cycles[2], dut.gated_cycles[3], dut.total_cycles);

        if (errors == 0) $display("SOC GATING TEST PASSED");
        else             $display("%0d ERROR(S)", errors);
        $finish;
    end
endmodule
