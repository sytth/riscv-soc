module gpio_ctrl (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        reg_wen,
    input  wire        reg_ren,
    input  wire [7:0]  reg_addr,
    input  wire [31:0] reg_wdata,
    output reg  [31:0] reg_rdata,

    input  wire [31:0] gpio_in,
    output wire [31:0] gpio_out,
    output wire [31:0] gpio_oe
);

    localparam ADDR_DATA_OUT = 8'h00;
    localparam ADDR_DATA_IN  = 8'h04;
    localparam ADDR_DIR      = 8'h08;
    localparam ADDR_SET      = 8'h0C;
    localparam ADDR_CLR      = 8'h10;

    reg [31:0] data_out_reg;
    reg [31:0] dir_reg;
    reg [31:0] gpio_in_ff1;
    reg [31:0] gpio_in_ff2;

    assign gpio_out = data_out_reg;
    assign gpio_oe  = dir_reg;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            gpio_in_ff1 <= 32'd0;
            gpio_in_ff2 <= 32'd0;
        end else begin
            gpio_in_ff1 <= gpio_in;
            gpio_in_ff2 <= gpio_in_ff1;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            data_out_reg <= 32'd0;
            dir_reg      <= 32'd0;
        end else if (reg_wen) begin
            case (reg_addr)
                ADDR_DATA_OUT: data_out_reg <= reg_wdata;
                ADDR_DIR:      dir_reg      <= reg_wdata;
                ADDR_SET:      data_out_reg <= data_out_reg | reg_wdata;
                ADDR_CLR:      data_out_reg <= data_out_reg & (~reg_wdata);
                default: ;
            endcase
        end
    end

    always @(*) begin
        reg_rdata = 32'd0;
        if (reg_ren) begin
            case (reg_addr)
                ADDR_DATA_OUT: reg_rdata = data_out_reg;
                ADDR_DATA_IN:  reg_rdata = gpio_in_ff2;
                ADDR_DIR:      reg_rdata = dir_reg;
                default:       reg_rdata = 32'd0;
            endcase
        end
    end

endmodule
