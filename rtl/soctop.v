module soctop(
    input         clk, rst_n,
    input         m_we, m_re,
    input  [31:0] m_addr, m_wdata,
    output reg [31:0] m_rdata,
    output        uart_txd,
    // monitor outputs
    output        window_done,
    output [27:0] act_count,
    output [27:0] idle_run
);
    // Address map: 0x0xxx SRAM, 0x1xxx MAC, 0x2xxx TIMER, 0x3xxx UART
    wire sel_mem  = (m_addr[15:12] == 4'h0);
    wire sel_mac  = (m_addr[15:12] == 4'h1);
    wire sel_tmr  = (m_addr[15:12] == 4'h2);
    wire sel_uart = (m_addr[15:12] == 4'h3);

    wire [31:0] rd_mem, rd_mac, rd_tmr, rd_uart;
    wire tmr_busy, uart_busy;

    // ---------- Activity requests (demand per block) ----------
    wire access = m_we | m_re;
    wire [3:0] active;
    assign active[0] = sel_mem  & access;               // SRAM
    assign active[1] = sel_mac  & access;               // MAC
    assign active[2] = (sel_tmr  & access) | tmr_busy;  // TIMER
    assign active[3] = (sel_uart & access) | uart_busy; // UART

    // ---------- Monitor + AI gating controller ----------
    wire [3:0] gate_en;
    gating_unit #(.N(4), .WINDOW(64), .CW(7)) u_gate (
        .clk(clk), .rst_n(rst_n), .active(active),
        .gate_en(gate_en),
        .window_done(window_done), .act_count(act_count), .idle_run(idle_run)
    );

    // ---------- Per-block gated clocks (wake in the same cycle as a request) ----------
    wire [3:0] run = ~gate_en | active;      // 1 = block clock runs
    wire [3:0] gclk;
    genvar gi;
    generate
        for (gi = 0; gi < 4; gi = gi + 1) begin : g_cg
            clk_gate u_cg (.clk(clk), .en(run[gi]), .gclk(gclk[gi]));
        end
    endgenerate

    // ---------- Blocks (now on their gated clocks) ----------
    sram     u_sram (.clk(gclk[0]), .sel(sel_mem), .we(m_we), .addr(m_addr[9:2]),
                     .wdata(m_wdata), .rdata(rd_mem));
    mac_unit u_mac  (.clk(gclk[1]), .rst_n(rst_n), .sel(sel_mac), .we(m_we),
                     .addr(m_addr[3:0]), .wdata(m_wdata), .rdata(rd_mac));
    timer    u_tmr  (.clk(gclk[2]), .rst_n(rst_n), .sel(sel_tmr), .we(m_we),
                     .addr(m_addr[3:0]), .wdata(m_wdata), .rdata(rd_tmr),
                     .busy(tmr_busy));
    uart_tx  u_uart (.clk(gclk[3]), .rst_n(rst_n), .sel(sel_uart), .we(m_we),
                     .addr(m_addr[3:0]), .wdata(m_wdata), .rdata(rd_uart),
                     .busy_o(uart_busy), .txd(uart_txd));

    always @(*) begin
        m_rdata = 32'b0;
        if      (sel_mem)  m_rdata = rd_mem;
        else if (sel_mac)  m_rdata = rd_mac;
        else if (sel_tmr)  m_rdata = rd_tmr;
        else if (sel_uart) m_rdata = rd_uart;
    end

    // ---------- Phase 5 bookkeeping: cycles each block spent gated ----------
    reg [31:0] total_cycles;
    reg [31:0] gated_cycles [0:3];
    integer k;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            total_cycles <= 32'd0;
            for (k = 0; k < 4; k = k + 1) gated_cycles[k] <= 32'd0;
        end else begin
            total_cycles <= total_cycles + 32'd1;
            for (k = 0; k < 4; k = k + 1)
                if (!run[k]) gated_cycles[k] <= gated_cycles[k] + 32'd1;
        end
    end
endmodule