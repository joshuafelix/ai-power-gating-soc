`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/30/2026 11:54:08 AM
// Design Name: 
// Module Name: tb_soc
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



module tb_soc;
    reg clk = 0, rst_n = 0, m_we = 0, m_re = 0;
    reg [31:0] m_addr = 0, m_wdata = 0;
    wire [31:0] m_rdata;
    wire uart_txd;

    soctop dut(.clk(clk), .rst_n(rst_n), .m_we(m_we), .m_re(m_re),
                .m_addr(m_addr), .m_wdata(m_wdata), .m_rdata(m_rdata),
                .uart_txd(uart_txd));

    always #5 clk = ~clk;   // 100 MHz

    task bus_write(input [31:0] addr, input [31:0] data);
    begin
        @(posedge clk); #1;
        m_addr = addr; m_wdata = data; m_we = 1;
        @(posedge clk); #1;
        m_we = 0;
    end
    endtask

    task bus_read(input [31:0] addr);
    begin
        @(posedge clk); #1;
        m_addr = addr; m_re = 1;
        @(posedge clk); #1;
        $display("READ  [%h] = %h  (t=%0t)", addr, m_rdata, $time);
        m_re = 0;
    end
    endtask

    integer i;
    initial begin
        #50 rst_n = 1;

        // --- Test 1: SRAM write/read ---
        bus_write(32'h0000_0000, 32'hDEADBEEF);
        bus_read (32'h0000_0000);

        // --- Test 2: MAC (3*4 + 5*6 = 42) ---
        bus_write(32'h0000_1008, 32'h2);          // clear acc
        bus_write(32'h0000_1000, 3);
        bus_write(32'h0000_1004, 4);
        bus_write(32'h0000_1008, 32'h1);          // acc += a*b
        bus_write(32'h0000_1000, 5);
        bus_write(32'h0000_1004, 6);
        bus_write(32'h0000_1008, 32'h1);
        bus_read (32'h0000_100C);                 // expect 0x2A

        // --- Test 3: Timer ---
        bus_write(32'h0000_2000, 1);              // enable
        repeat (50) @(posedge clk);
        bus_read (32'h0000_2004);

        // --- Test 4: UART sends 'A' (0x41) ---
        bus_write(32'h0000_3000, 32'h41);
        repeat (300) @(posedge clk);
        bus_read (32'h0000_3004);                 // busy should be 0

        // --- Test 5: stop timer, then MAC burst, then idle ---
        bus_write(32'h0000_2000, 0);              // disable timer
        repeat (20) begin
            bus_write(32'h0000_1000, 7);
            bus_write(32'h0000_1004, 8);
            bus_write(32'h0000_1008, 32'h1);
        end
        // --- Idle period (this is where power gating will help later) ---
        repeat (500) @(posedge clk);

        $display("Simulation complete");
        $finish;
    end
endmodule
