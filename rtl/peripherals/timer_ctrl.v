module timer_ctrl (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        reg_wen,
    input  wire        reg_ren,
    input  wire [7:0]  reg_addr,
    input  wire [31:0] reg_wdata,
    output reg  [31:0] reg_rdata,

    output wire        timer_irq
);

    localparam ADDR_CTRL     = 8'h00;
    localparam ADDR_CMP      = 8'h04;
    localparam ADDR_COUNT    = 8'h08;
    localparam ADDR_PRESCALE = 8'h0C;
    localparam ADDR_STATUS   = 8'h10;

    reg [2:0]  ctrl_reg;
    reg [31:0] cmp_reg;
    reg [31:0] count_reg;
    reg [31:0] prescale_reg;
    reg [31:0] prescale_cnt;
    reg        status_timeout;

    wire enable;
    wire auto_reload;
    wire irq_en;
    wire prescale_tick;

    assign enable        = ctrl_reg[0];
    assign auto_reload   = ctrl_reg[1];
    assign irq_en        = ctrl_reg[2];
    assign prescale_tick = (prescale_cnt >= prescale_reg);
    assign timer_irq     = status_timeout && irq_en;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ctrl_reg       <= 3'd0;
            cmp_reg        <= 32'hFFFF_FFFF;
            count_reg      <= 32'd0;
            prescale_reg   <= 32'd0;
            prescale_cnt   <= 32'd0;
            status_timeout <= 1'b0;
        end else begin
            if (enable && !(reg_wen && (reg_addr == ADDR_COUNT))) begin
                if (prescale_tick) begin
                    prescale_cnt <= 32'd0;
                    if (count_reg == cmp_reg) begin
                        status_timeout <= 1'b1;
                        if (auto_reload) begin
                            count_reg <= 32'd0;
                        end else begin
                            ctrl_reg[0] <= 1'b0;
                        end
                    end else begin
                        count_reg <= count_reg + 32'd1;
                    end
                end else begin
                    prescale_cnt <= prescale_cnt + 32'd1;
                end
            end else if (!enable) begin
                prescale_cnt <= 32'd0;
            end

            if (reg_wen) begin
                case (reg_addr)
                    ADDR_CTRL:     ctrl_reg     <= reg_wdata[2:0];
                    ADDR_CMP:      cmp_reg      <= reg_wdata;
                    ADDR_COUNT: begin
                        count_reg    <= reg_wdata;
                        prescale_cnt <= 32'd0;
                    end
                    ADDR_PRESCALE: begin
                        prescale_reg <= reg_wdata;
                        prescale_cnt <= 32'd0;
                    end
                    ADDR_STATUS: begin
                        if (reg_wdata[0]) begin
                            status_timeout <= 1'b0;
                        end
                    end
                    default: ;
                endcase
            end
        end
    end

    always @(*) begin
        reg_rdata = 32'd0;
        if (reg_ren) begin
            case (reg_addr)
                ADDR_CTRL:     reg_rdata = {29'd0, ctrl_reg};
                ADDR_CMP:      reg_rdata = cmp_reg;
                ADDR_COUNT:    reg_rdata = count_reg;
                ADDR_PRESCALE: reg_rdata = prescale_reg;
                ADDR_STATUS:   reg_rdata = {31'd0, status_timeout};
                default:       reg_rdata = 32'd0;
            endcase
        end
    end

endmodule
