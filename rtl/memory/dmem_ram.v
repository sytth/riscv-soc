module dmem_ram #(
    parameter DEPTH = 4096
) (
    input  wire        clk,
    input  wire        wen,
    input  wire        ren,
    input  wire [31:0] addr,
    input  wire [31:0] wdata,
    input  wire [3:0]  wstrb,
    output wire [31:0] rdata
);

    reg [31:0] mem [0:DEPTH-1];
    wire [11:0] word_idx;
    integer i;

    assign word_idx = addr[13:2];

    initial begin
        for (i = 0; i < DEPTH; i = i + 1) begin
            mem[i] = 32'd0;
        end
    end

    always @(posedge clk) begin
        if (wen) begin
            if (wstrb[0]) mem[word_idx][7:0]   <= wdata[7:0];
            if (wstrb[1]) mem[word_idx][15:8]  <= wdata[15:8];
            if (wstrb[2]) mem[word_idx][23:16] <= wdata[23:16];
            if (wstrb[3]) mem[word_idx][31:24] <= wdata[31:24];
        end
    end

    assign rdata = ren ? mem[word_idx] : 32'd0;

endmodule
