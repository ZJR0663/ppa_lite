`timescale 1ns/1ps

module tb_ppa_lab1;

    logic        PCLK;
    logic        PRESETn;
    logic        PSEL;
    logic        PENABLE;
    logic        PWRITE;
    logic [11:0] PADDR;
    logic [31:0] PWDATA;
    logic [31:0] PRDATA;
    logic        PREADY;
    logic        PSLVERR;
    logic        irq_o;

    logic        busy_i;
    logic        done_i;
    logic        format_ok_i;
    logic        length_error_i;
    logic        type_error_i;
    logic        chk_error_i;
    logic [5:0]  res_pkt_len_i;
    logic [7:0]  res_pkt_type_i;
    logic [7:0]  res_payload_sum_i;
    logic [7:0]  res_payload_xor_i;

    logic        pkt_mem_we_mon;
    logic [2:0]  pkt_mem_addr_mon;
    logic [31:0] pkt_mem_wdata_mon;

    int errors;
    bit slverr;
    logic [31:0] rdata;
    logic [31:0] pattern;
    string testname;

    lab1_dut dut (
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
        .irq_o(irq_o),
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
        .pkt_mem_we_mon(pkt_mem_we_mon),
        .pkt_mem_addr_mon(pkt_mem_addr_mon),
        .pkt_mem_wdata_mon(pkt_mem_wdata_mon)
    );

    `include "apb_tasks.svh"

    always #5 PCLK = ~PCLK;

    task automatic expect_true(input bit cond, input string msg);
    begin
        if (!cond) begin
            $display("[FAIL] %s", msg);
            errors++;
        end else begin
            $display("[PASS] %s", msg);
        end
    end
    endtask

    task automatic expect_eq32(input logic [31:0] got, input logic [31:0] exp, input string msg);
    begin
        if (got !== exp) begin
            $display("[FAIL] %s | got=0x%08h exp=0x%08h", msg, got, exp);
            errors++;
        end else begin
            $display("[PASS] %s | value=0x%08h", msg, got);
        end
    end
    endtask

    task automatic test_defaults;
    begin
        $display("\n[TEST] smoke_defaults");

        apb_read(12'h000, rdata, slverr);
        expect_true(!slverr, "CTRL read has no PSLVERR");
        expect_eq32(rdata, 32'h00000000, "CTRL reset value");

        apb_read(12'h004, rdata, slverr);
        expect_true(!slverr, "CFG read has no PSLVERR");
        expect_eq32(rdata, 32'h000000F1, "CFG reset value");

        apb_read(12'h008, rdata, slverr);
        expect_true(!slverr, "STATUS read has no PSLVERR");
        expect_eq32(rdata, 32'h00000000, "STATUS reset value");
    end
    endtask

    task automatic test_pktmem;
        int i;
    begin
        $display("\n[TEST] smoke_pktmem");

        for (i = 0; i < 8; i++) begin
            pattern = 32'hA5A50000 + i;
            apb_write(12'h040 + (i * 4), pattern, slverr);
            expect_true(!slverr, $sformatf("PKT_MEM write word%0d no PSLVERR", i));
            @(posedge PCLK);
            #1;
            expect_eq32(dut.u_sram.mem[i], pattern, $sformatf("SRAM word%0d mapped correctly", i));
        end
    end
    endtask

    task automatic test_respath;
    begin
        $display("\n[TEST] smoke_respath");

        res_pkt_len_i      = 6'd8;
        res_pkt_type_i     = 8'h02;
        res_payload_sum_i  = 8'h0A;
        res_payload_xor_i  = 8'h04;
        format_ok_i        = 1'b1;

        apb_read(12'h018, rdata, slverr);
        expect_true(!slverr, "RES_PKT_LEN read has no PSLVERR");
        expect_eq32(rdata, 32'h00000008, "RES_PKT_LEN read path");

        apb_read(12'h01C, rdata, slverr);
        expect_true(!slverr, "RES_PKT_TYPE read has no PSLVERR");
        expect_eq32(rdata, 32'h00000002, "RES_PKT_TYPE read path");

        apb_read(12'h020, rdata, slverr);
        expect_true(!slverr, "RES_PAYLOAD_SUM read has no PSLVERR");
        expect_eq32(rdata, 32'h0000000A, "RES_PAYLOAD_SUM read path");

        apb_read(12'h024, rdata, slverr);
        expect_true(!slverr, "RES_PAYLOAD_XOR read has no PSLVERR");
        expect_eq32(rdata, 32'h00000004, "RES_PAYLOAD_XOR read path");
    end
    endtask

    initial begin
        PCLK    = 1'b0;
        PRESETn = 1'b0;
        PSEL    = 1'b0;
        PENABLE = 1'b0;
        PWRITE  = 1'b0;
        PADDR   = 12'd0;
        PWDATA  = 32'd0;

        busy_i           = 1'b0;
        done_i           = 1'b0;
        format_ok_i      = 1'b0;
        length_error_i   = 1'b0;
        type_error_i     = 1'b0;
        chk_error_i      = 1'b0;
        res_pkt_len_i    = 6'd0;
        res_pkt_type_i   = 8'd0;
        res_payload_sum_i= 8'd0;
        res_payload_xor_i= 8'd0;

        errors = 0;

        repeat (4) @(posedge PCLK);
        PRESETn = 1'b1;

        if (!$value$plusargs("TESTNAME=%s", testname)) begin
            testname = "smoke_defaults";
        end

        if (testname == "smoke_defaults") begin
            test_defaults();
        end else if (testname == "smoke_pktmem") begin
            test_pktmem();
        end else if (testname == "smoke_respath") begin
            test_respath();
        end else begin
            $display("[FAIL] Unknown TESTNAME=%s", testname);
            errors++;
        end

        if (errors == 0) begin
            $display("\n[TB PASS] TESTNAME=%s", testname);
        end else begin
            $display("\n[TB FAIL] TESTNAME=%s errors=%0d", testname, errors);
            $fatal(1);
        end

        #20;
        $finish;
    end

endmodule
