task automatic apb_write(
    input  logic [11:0] addr,
    input  logic [31:0] data,
    output bit          slverr
);
begin
    @(negedge PCLK);
    PSEL    <= 1'b1;
    PENABLE <= 1'b0;
    PWRITE  <= 1'b1;
    PADDR   <= addr;
    PWDATA  <= data;

    @(negedge PCLK);
    PENABLE <= 1'b1;

    @(posedge PCLK);
    slverr = PSLVERR;

    @(negedge PCLK);
    PSEL    <= 1'b0;
    PENABLE <= 1'b0;
    PWRITE  <= 1'b0;
    PADDR   <= 12'd0;
    PWDATA  <= 32'd0;
end
endtask

task automatic apb_read(
    input  logic [11:0] addr,
    output logic [31:0] data,
    output bit          slverr
);
begin
    @(negedge PCLK);
    PSEL    <= 1'b1;
    PENABLE <= 1'b0;
    PWRITE  <= 1'b0;
    PADDR   <= addr;
    PWDATA  <= 32'd0;

    @(negedge PCLK);
    PENABLE <= 1'b1;

    @(posedge PCLK);
    data   = PRDATA;
    slverr = PSLVERR;

    @(negedge PCLK);
    PSEL    <= 1'b0;
    PENABLE <= 1'b0;
    PADDR   <= 12'd0;
end
endtask
