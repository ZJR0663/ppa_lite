module lab1_dut (
    input  logic        PCLK,
    input  logic        PRESETn,
    input  logic        PSEL,
    input  logic        PENABLE,
    input  logic        PWRITE,
    input  logic [11:0] PADDR,
    input  logic [31:0] PWDATA,
    output logic [31:0] PRDATA,
    output logic        PREADY,
    output logic        PSLVERR,
    output logic        irq_o,

    input  logic        busy_i,
    input  logic        done_i,
    input  logic        format_ok_i,
    input  logic        length_error_i,
    input  logic        type_error_i,
    input  logic        chk_error_i,
    input  logic [5:0]  res_pkt_len_i,
    input  logic [7:0]  res_pkt_type_i,
    input  logic [7:0]  res_payload_sum_i,
    input  logic [7:0]  res_payload_xor_i,

    output logic        pkt_mem_we_mon,
    output logic [2:0]  pkt_mem_addr_mon,
    output logic [31:0] pkt_mem_wdata_mon
);

    logic        enable_s;
    logic        start_s;
    logic        algo_mode_s;
    logic [3:0]  type_mask_s;
    logic [5:0]  exp_pkt_len_s;
    logic        done_irq_en_s;
    logic        err_irq_en_s;
    logic        pkt_mem_we_s;
    logic [2:0]  pkt_mem_addr_s;
    logic [31:0] pkt_mem_wdata_s;

    logic [31:0] sram_rd_data_unused;

    assign pkt_mem_we_mon    = pkt_mem_we_s;
    assign pkt_mem_addr_mon  = pkt_mem_addr_s;
    assign pkt_mem_wdata_mon = pkt_mem_wdata_s;

    apb_slave_if u_m1 (
        .PCLK(PCLK),
        .PRESETn(PRESETn),
        .PSEL(PSEL),
        .PENABLE(PENABLE),
        .PWRITE(PWRITE),
        .PADDR(PADDR),
        .PWDATA(PWDATA),
        .PRDATA(PRDATA),
        .PREADY(PREADY),
        .PSLVERR(PSLVERR),
        .enable_o(enable_s),
        .start_o(start_s),
        .algo_mode_o(algo_mode_s),
        .type_mask_o(type_mask_s),
        .exp_pkt_len_o(exp_pkt_len_s),
        .done_irq_en_o(done_irq_en_s),
        .err_irq_en_o(err_irq_en_s),
        .pkt_mem_we_o(pkt_mem_we_s),
        .pkt_mem_addr_o(pkt_mem_addr_s),
        .pkt_mem_wdata_o(pkt_mem_wdata_s),
        .busy_i(busy_i),
        .done_i(done_i),
        .format_ok_i(format_ok_i),
        .length_error_i(length_error_i),
        .type_error_i(type_error_i),
        .chk_error_i(chk_error_i),
        .res_pkt_len_i(res_pkt_len_i),
        .res_pkt_type_i(res_pkt_type_i),
        .res_payload_sum_i(res_payload_sum_i),
        .res_payload_xor_i(res_payload_xor_i),
        .irq_o(irq_o)
    );

    packet_sram u_sram (
        .clk(PCLK),
        .rst_n(PRESETn),
        .wr_en(pkt_mem_we_s),
        .wr_addr(pkt_mem_addr_s),
        .wr_data(pkt_mem_wdata_s),
        .rd_en(1'b0),
        .rd_addr(3'd0),
        .rd_data(sram_rd_data_unused)
    );

endmodule
