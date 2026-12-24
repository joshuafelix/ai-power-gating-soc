module soc_top(
    input         clk, rst_n,
    input         m_we, m_re,
    input  [31:0] m_addr, m_wdata,
    output reg [31:0] m_rdata,
    output        uart_txd
);
    // Address map: 0x0xxx SRAM, 0x1xxx MAC, 0x2xxx TIMER, 0x3xxx UART
    wire sel_mem  = (m_addr[15:12] == 4'h0);
    wire sel_mac  = (m_addr[15:12] == 4'h1);
    wire sel_tmr  = (m_addr[15:12] == 4'h2);
    wire sel_uart = (m_addr[15:12] == 4'h3);

    wire [31:0] rd_mem, rd_mac, rd_tmr, rd_uart;

    sram     u_sram (.clk(clk), .sel(sel_mem), .we(m_we), .addr(m_addr[9:2]),
                     .wdata(m_wdata), .rdata(rd_mem));
    mac_unit u_mac  (.clk(clk), .rst_n(rst_n), .sel(sel_mac), .we(m_we),
                     .addr(m_addr[3:0]), .wdata(m_wdata), .rdata(rd_mac));
    timer    u_tmr  (.clk(clk), .rst_n(rst_n), .sel(sel_tmr), .we(m_we),
                     .addr(m_addr[3:0]), .wdata(m_wdata), .rdata(rd_tmr));
    uart_tx  u_uart (.clk(clk), .rst_n(rst_n), .sel(sel_uart), .we(m_we),
                     .addr(m_addr[3:0]), .wdata(m_wdata), .rdata(rd_uart),
                     .txd(uart_txd));

    always @(*) begin
        m_rdata = 32'b0;
        if      (sel_mem)  m_rdata = rd_mem;
        else if (sel_mac)  m_rdata = rd_mac;
        else if (sel_tmr)  m_rdata = rd_tmr;
        else if (sel_uart) m_rdata = rd_uart;
    end
endmodule