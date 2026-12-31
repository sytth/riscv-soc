module apb_gpio_wrapper #(
    parameter WAIT_STATES = 0
) (
    input  wire        pclk,
    input  wire        presetn,
    input  wire        psel,
    input  wire        penable,
    input  wire        pwrite,
    input  wire [31:0] paddr,
    input  wire [31:0] pwdata,
    input  wire [3:0]  pstrb,
    output wire [31:0] prdata,
    output wire        pready,
    output wire        pslverr,

    input  wire [31:0] gpio_in,
    output wire [31:0] gpio_out,
    output wire [31:0] gpio_oe
);

    reg  [7:0] wait_cnt;
    wire       reg_wen;
    wire       reg_ren;

    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            wait_cnt <= 8'd0;
        end else if (psel && penable) begin
            if (wait_cnt < WAIT_STATES) begin
                wait_cnt <= wait_cnt + 8'd1;
            end else begin
                wait_cnt <= 8'd0;
            end
        end else begin
            wait_cnt <= 8'd0;
        end
    end

    assign pready  = (WAIT_STATES == 0) ? 1'b1 : (psel && penable && (wait_cnt == WAIT_STATES));
    assign pslverr = 1'b0;

    assign reg_wen = psel && penable && pready && pwrite;
    assign reg_ren = psel && penable && (!pwrite);

    gpio_ctrl u_gpio_ctrl (
        .clk       (pclk),
        .rst_n     (presetn),
        .reg_wen   (reg_wen),
        .reg_ren   (reg_ren),
        .reg_addr  (paddr[7:0]),
        .reg_wdata (pwdata),
        .reg_rdata (prdata),
        .gpio_in   (gpio_in),
        .gpio_out  (gpio_out),
        .gpio_oe   (gpio_oe)
    );

endmodule
