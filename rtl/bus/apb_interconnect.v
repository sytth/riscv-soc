module apb_interconnect (
    input  wire        psel_req,
    input  wire [31:0] paddr,
    output reg  [31:0] prdata,
    output reg         pready,
    output reg         pslverr,

    output wire        psel0,
    input  wire [31:0] prdata0,
    input  wire        pready0,
    input  wire        pslverr0,

    output wire        psel1,
    input  wire [31:0] prdata1,
    input  wire        pready1,
    input  wire        pslverr1
);

    wire sel_gpio;
    wire sel_timer;

    assign sel_gpio  = (paddr[31:12] == 20'h40000);
    assign sel_timer = (paddr[31:12] == 20'h40001);

    assign psel0 = psel_req && sel_gpio;
    assign psel1 = psel_req && sel_timer;

    always @(*) begin
        if (psel0) begin
            prdata  = prdata0;
            pready  = pready0;
            pslverr = pslverr0;
        end else if (psel1) begin
            prdata  = prdata1;
            pready  = pready1;
            pslverr = pslverr1;
        end else if (psel_req) begin
            prdata  = 32'd0;
            pready  = 1'b1;
            pslverr = 1'b1;
        end else begin
            prdata  = 32'd0;
            pready  = 1'b1;
            pslverr = 1'b0;
        end
    end

endmodule
