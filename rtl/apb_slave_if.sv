module apb_slave_if (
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

    output logic        enable_o,
    output logic        start_o,
    output logic        algo_mode_o,
    output logic [3:0]  type_mask_o,
    output logic [5:0]  exp_pkt_len_o,
    output logic        done_irq_en_o,
    output logic        err_irq_en_o,

    output logic        pkt_mem_we_o,
    output logic [2:0]  pkt_mem_addr_o,
    output logic [31:0] pkt_mem_wdata_o,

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

    output logic        irq_o
);

    localparam logic [11:0] ADDR_CTRL          = 12'h000;
    localparam logic [11:0] ADDR_CFG           = 12'h004;
    localparam logic [11:0] ADDR_STATUS        = 12'h008;
    localparam logic [11:0] ADDR_IRQ_EN        = 12'h00C;
    localparam logic [11:0] ADDR_IRQ_STA       = 12'h010;
    localparam logic [11:0] ADDR_PKT_LEN_EXP   = 12'h014;
    localparam logic [11:0] ADDR_RES_PKT_LEN   = 12'h018;
    localparam logic [11:0] ADDR_RES_PKT_TYPE  = 12'h01C;
    localparam logic [11:0] ADDR_RES_PLD_SUM   = 12'h020;
    localparam logic [11:0] ADDR_RES_PLD_XOR   = 12'h024;
    localparam logic [11:0] ADDR_ERR_FLAG      = 12'h028;

    logic enable_r;
    logic algo_mode_r;
    logic [3:0] type_mask_r;
    logic [5:0] exp_pkt_len_r;
    logic done_irq_en_r;
    logic err_irq_en_r;
    logic done_irq_r;
    logic err_irq_r;
    logic done_i_d;

    logic pslverr_c;
    logic apb_access;
    logic done_rise;

    assign apb_access = PSEL && PENABLE;
    assign done_rise  = done_i && !done_i_d;

    assign PREADY = 1'b1;
    assign irq_o  = done_irq_r | err_irq_r;

    assign enable_o      = enable_r;
    assign algo_mode_o   = algo_mode_r;
    assign type_mask_o   = type_mask_r;
    assign exp_pkt_len_o = exp_pkt_len_r;
    assign done_irq_en_o = done_irq_en_r;
    assign err_irq_en_o  = err_irq_en_r;

    function automatic logic is_pkt_mem_addr(input logic [11:0] addr);
        is_pkt_mem_addr = (addr >= 12'h040) && (addr <= 12'h05C) && (addr[1:0] == 2'b00);
    endfunction

    function automatic logic is_defined_addr(input logic [11:0] addr);
        case (addr)
            ADDR_CTRL,
            ADDR_CFG,
            ADDR_STATUS,
            ADDR_IRQ_EN,
            ADDR_IRQ_STA,
            ADDR_PKT_LEN_EXP,
            ADDR_RES_PKT_LEN,
            ADDR_RES_PKT_TYPE,
            ADDR_RES_PLD_SUM,
            ADDR_RES_PLD_XOR,
            ADDR_ERR_FLAG: is_defined_addr = 1'b1;
            default:       is_defined_addr = is_pkt_mem_addr(addr);
        endcase
    endfunction

    always_comb begin
        pslverr_c = 1'b0;
        if (apb_access) begin
            if (!is_defined_addr(PADDR)) begin
                pslverr_c = 1'b1;
            end else if (PWRITE) begin
                case (PADDR)
                    ADDR_STATUS,
                    ADDR_RES_PKT_LEN,
                    ADDR_RES_PKT_TYPE,
                    ADDR_RES_PLD_SUM,
                    ADDR_RES_PLD_XOR,
                    ADDR_ERR_FLAG: pslverr_c = 1'b1;
                    default: begin
                        if (is_pkt_mem_addr(PADDR) && busy_i) begin
                            pslverr_c = 1'b1;
                        end
                    end
                endcase
            end
        end
    end

    assign PSLVERR = pslverr_c;

    always_ff @(posedge PCLK or negedge PRESETn) begin
        if (!PRESETn) begin
            enable_r        <= 1'b0;
            algo_mode_r     <= 1'b1;
            type_mask_r     <= 4'b1111;
            exp_pkt_len_r   <= 6'd0;
            done_irq_en_r   <= 1'b0;
            err_irq_en_r    <= 1'b0;
            done_irq_r      <= 1'b0;
            err_irq_r       <= 1'b0;
            done_i_d        <= 1'b0;
            start_o         <= 1'b0;
            pkt_mem_we_o    <= 1'b0;
            pkt_mem_addr_o  <= 3'd0;
            pkt_mem_wdata_o <= 32'd0;
        end else begin
            done_i_d     <= done_i;
            start_o      <= 1'b0;
            pkt_mem_we_o <= 1'b0;

            if (done_rise && done_irq_en_r) begin
                done_irq_r <= 1'b1;
            end

            if (done_rise && err_irq_en_r && (length_error_i || type_error_i || chk_error_i)) begin
                err_irq_r <= 1'b1;
            end

            if (apb_access && PWRITE && !pslverr_c) begin
                case (PADDR)
                    ADDR_CTRL: begin
                        enable_r <= PWDATA[0];
                        if (PWDATA[1] && enable_r && !busy_i) begin
                            start_o <= 1'b1;
                        end
                    end
                    ADDR_CFG: begin
                        algo_mode_r <= PWDATA[0];
                        type_mask_r <= PWDATA[7:4];
                    end
                    ADDR_IRQ_EN: begin
                        done_irq_en_r <= PWDATA[0];
                        err_irq_en_r  <= PWDATA[1];
                    end
                    ADDR_IRQ_STA: begin
                        if (PWDATA[0]) done_irq_r <= 1'b0;
                        if (PWDATA[1]) err_irq_r  <= 1'b0;
                    end
                    ADDR_PKT_LEN_EXP: begin
                        exp_pkt_len_r <= PWDATA[5:0];
                    end
                    default: begin
                        if (is_pkt_mem_addr(PADDR)) begin
                            pkt_mem_we_o    <= 1'b1;
                            pkt_mem_addr_o  <= PADDR[4:2];
                            pkt_mem_wdata_o <= PWDATA;
                        end
                    end
                endcase
            end
        end
    end

    always_comb begin
        PRDATA = 32'd0;
        if (apb_access && !PWRITE) begin
            case (PADDR)
                ADDR_CTRL: begin
                    PRDATA[0] = enable_r;
                end
                ADDR_CFG: begin
                    PRDATA[0]   = algo_mode_r;
                    PRDATA[7:4] = type_mask_r;
                end
                ADDR_STATUS: begin
                    PRDATA[0] = busy_i;
                    PRDATA[1] = done_i;
                    PRDATA[2] = length_error_i | type_error_i | chk_error_i;
                    PRDATA[3] = format_ok_i;
                end
                ADDR_IRQ_EN: begin
                    PRDATA[0] = done_irq_en_r;
                    PRDATA[1] = err_irq_en_r;
                end
                ADDR_IRQ_STA: begin
                    PRDATA[0] = done_irq_r;
                    PRDATA[1] = err_irq_r;
                end
                ADDR_PKT_LEN_EXP: begin
                    PRDATA[5:0] = exp_pkt_len_r;
                end
                ADDR_RES_PKT_LEN: begin
                    PRDATA[5:0] = res_pkt_len_i;
                end
                ADDR_RES_PKT_TYPE: begin
                    PRDATA[7:0] = res_pkt_type_i;
                end
                ADDR_RES_PLD_SUM: begin
                    PRDATA[7:0] = res_payload_sum_i;
                end
                ADDR_RES_PLD_XOR: begin
                    PRDATA[7:0] = res_payload_xor_i;
                end
                ADDR_ERR_FLAG: begin
                    PRDATA[0] = length_error_i;
                    PRDATA[1] = type_error_i;
                    PRDATA[2] = chk_error_i;
                end
                default: begin
                    PRDATA = 32'd0;
                end
            endcase
        end
    end

endmodule
