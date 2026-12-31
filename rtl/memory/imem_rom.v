module imem_rom #(
    parameter DEPTH    = 4096,
    parameter INIT_HEX = ""
) (
    input  wire [31:0] addr,
    output wire [31:0] rdata
);

    reg [31:0] mem [0:DEPTH-1];
    integer i;

    initial begin
        for (i = 0; i < DEPTH; i = i + 1) begin
            mem[i] = 32'h0000_0013;
        end
        if (INIT_HEX != "") begin
            $readmemh(INIT_HEX, mem);
        end
    end

    assign rdata = mem[addr[13:2]];

endmodule
