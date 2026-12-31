module hazard_forwarding (

    input  wire [4:0] id_rs1_addr,
    input  wire [4:0] id_rs2_addr,

    input  wire [4:0] ex_rs1_addr,
    input  wire [4:0] ex_rs2_addr,
    input  wire [4:0] ex_rd_addr,
    input  wire       ex_mem_read,

    input  wire       mem_reg_write,
    input  wire [4:0] mem_rd_addr,

    input  wire       wb_reg_write,
    input  wire [4:0] wb_rd_addr,

    input  wire       ex_mispredict,
    input  wire       apb_stall,

    output reg  [1:0] forward_a,
    output reg  [1:0] forward_b,

    output wire       pc_stall,
    output wire       if_id_stall,
    output wire       id_ex_stall,
    output wire       ex_mem_stall,
    output wire       mem_wb_stall,
    output wire       if_id_flush,
    output wire       id_ex_flush
);

    wire load_use_hazard;

    assign load_use_hazard = ex_mem_read && (ex_rd_addr != 5'd0) &&
                             ((ex_rd_addr == id_rs1_addr) || (ex_rd_addr == id_rs2_addr));

    always @(*) begin
        if (mem_reg_write && (mem_rd_addr != 5'd0) && (mem_rd_addr == ex_rs1_addr)) begin
            forward_a = 2'b01;
        end else if (wb_reg_write && (wb_rd_addr != 5'd0) && (wb_rd_addr == ex_rs1_addr)) begin
            forward_a = 2'b10;
        end else begin
            forward_a = 2'b00;
        end
    end

    always @(*) begin
        if (mem_reg_write && (mem_rd_addr != 5'd0) && (mem_rd_addr == ex_rs2_addr)) begin
            forward_b = 2'b01;
        end else if (wb_reg_write && (wb_rd_addr != 5'd0) && (wb_rd_addr == ex_rs2_addr)) begin
            forward_b = 2'b10;
        end else begin
            forward_b = 2'b00;
        end
    end

    assign pc_stall     = apb_stall || load_use_hazard;
    assign if_id_stall  = apb_stall || load_use_hazard;
    assign id_ex_stall  = apb_stall;
    assign ex_mem_stall = apb_stall;
    assign mem_wb_stall = apb_stall;

    assign if_id_flush  = (!apb_stall) && ex_mispredict;
    assign id_ex_flush  = (!apb_stall) && (ex_mispredict || load_use_hazard);

endmodule
