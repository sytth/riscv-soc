module pipeline_regs (
    input  wire        clk,
    input  wire        rst_n,

    input  wire        if_id_stall,
    input  wire        if_id_flush,
    input  wire        id_ex_stall,
    input  wire        id_ex_flush,
    input  wire        ex_mem_stall,
    input  wire        mem_wb_stall,

    input  wire [31:0] if_pc,
    input  wire [31:0] if_inst,
    input  wire        if_pred_taken,
    input  wire [31:0] if_pred_target,

    output reg  [31:0] id_pc,
    output reg  [31:0] id_inst,
    output reg         id_pred_taken,
    output reg  [31:0] id_pred_target,

    input  wire [31:0] id_pc_in,
    input  wire [31:0] id_rs1_data,
    input  wire [31:0] id_rs2_data,
    input  wire [31:0] id_imm,
    input  wire [4:0]  id_rs1_addr,
    input  wire [4:0]  id_rs2_addr,
    input  wire [4:0]  id_rd_addr,
    input  wire [2:0]  id_funct3,
    input  wire        id_reg_write,
    input  wire        id_mem_read,
    input  wire        id_mem_write,
    input  wire        id_is_branch,
    input  wire        id_is_jal,
    input  wire        id_is_jalr,
    input  wire        id_alu_src_a_pc,
    input  wire        id_alu_src_b_imm,
    input  wire [1:0]  id_wb_sel,
    input  wire [3:0]  id_alu_op,
    input  wire        id_pred_taken_in,
    input  wire [31:0] id_pred_target_in,

    output reg  [31:0] ex_pc,
    output reg  [31:0] ex_rs1_data,
    output reg  [31:0] ex_rs2_data,
    output reg  [31:0] ex_imm,
    output reg  [4:0]  ex_rs1_addr,
    output reg  [4:0]  ex_rs2_addr,
    output reg  [4:0]  ex_rd_addr,
    output reg  [2:0]  ex_funct3,
    output reg         ex_reg_write,
    output reg         ex_mem_read,
    output reg         ex_mem_write,
    output reg         ex_is_branch,
    output reg         ex_is_jal,
    output reg         ex_is_jalr,
    output reg         ex_alu_src_a_pc,
    output reg         ex_alu_src_b_imm,
    output reg  [1:0]  ex_wb_sel,
    output reg  [3:0]  ex_alu_op,
    output reg         ex_pred_taken,
    output reg  [31:0] ex_pred_target,

    input  wire [31:0] ex_pc_plus4,
    input  wire [31:0] ex_alu_result,
    input  wire [31:0] ex_store_data,
    input  wire [4:0]  ex_rd_addr_in,
    input  wire [2:0]  ex_funct3_in,
    input  wire        ex_reg_write_in,
    input  wire        ex_mem_read_in,
    input  wire        ex_mem_write_in,
    input  wire [1:0]  ex_wb_sel_in,

    output reg  [31:0] mem_pc_plus4,
    output reg  [31:0] mem_alu_result,
    output reg  [31:0] mem_store_data,
    output reg  [4:0]  mem_rd_addr,
    output reg  [2:0]  mem_funct3,
    output reg         mem_reg_write,
    output reg         mem_mem_read,
    output reg         mem_mem_write,
    output reg  [1:0]  mem_wb_sel,

    input  wire [31:0] mem_pc_plus4_in,
    input  wire [31:0] mem_alu_result_in,
    input  wire [31:0] mem_load_data,
    input  wire [4:0]  mem_rd_addr_in,
    input  wire        mem_reg_write_in,
    input  wire [1:0]  mem_wb_sel_in,

    output reg  [31:0] wb_pc_plus4,
    output reg  [31:0] wb_alu_result,
    output reg  [31:0] wb_load_data,
    output reg  [4:0]  wb_rd_addr,
    output reg         wb_reg_write,
    output reg  [1:0]  wb_wb_sel
);

    localparam NOP_INST = 32'h0000_0013;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            id_pc          <= 32'd0;
            id_inst        <= NOP_INST;
            id_pred_taken  <= 1'b0;
            id_pred_target <= 32'd0;
        end else if (if_id_flush) begin
            id_pc          <= 32'd0;
            id_inst        <= NOP_INST;
            id_pred_taken  <= 1'b0;
            id_pred_target <= 32'd0;
        end else if (!if_id_stall) begin
            id_pc          <= if_pc;
            id_inst        <= if_inst;
            id_pred_taken  <= if_pred_taken;
            id_pred_target <= if_pred_target;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            ex_pc            <= 32'd0;
            ex_rs1_data      <= 32'd0;
            ex_rs2_data      <= 32'd0;
            ex_imm           <= 32'd0;
            ex_rs1_addr      <= 5'd0;
            ex_rs2_addr      <= 5'd0;
            ex_rd_addr       <= 5'd0;
            ex_funct3        <= 3'd0;
            ex_reg_write     <= 1'b0;
            ex_mem_read      <= 1'b0;
            ex_mem_write     <= 1'b0;
            ex_is_branch     <= 1'b0;
            ex_is_jal        <= 1'b0;
            ex_is_jalr       <= 1'b0;
            ex_alu_src_a_pc  <= 1'b0;
            ex_alu_src_b_imm <= 1'b0;
            ex_wb_sel        <= 2'd0;
            ex_alu_op        <= 4'd0;
            ex_pred_taken    <= 1'b0;
            ex_pred_target   <= 32'd0;
        end else if (id_ex_flush) begin
            ex_pc            <= 32'd0;
            ex_rs1_data      <= 32'd0;
            ex_rs2_data      <= 32'd0;
            ex_imm           <= 32'd0;
            ex_rs1_addr      <= 5'd0;
            ex_rs2_addr      <= 5'd0;
            ex_rd_addr       <= 5'd0;
            ex_funct3        <= 3'd0;
            ex_reg_write     <= 1'b0;
            ex_mem_read      <= 1'b0;
            ex_mem_write     <= 1'b0;
            ex_is_branch     <= 1'b0;
            ex_is_jal        <= 1'b0;
            ex_is_jalr       <= 1'b0;
            ex_alu_src_a_pc  <= 1'b0;
            ex_alu_src_b_imm <= 1'b0;
            ex_wb_sel        <= 2'd0;
            ex_alu_op        <= 4'd0;
            ex_pred_taken    <= 1'b0;
            ex_pred_target   <= 32'd0;
        end else if (!id_ex_stall) begin
            ex_pc            <= id_pc_in;
            ex_rs1_data      <= id_rs1_data;
            ex_rs2_data      <= id_rs2_data;
            ex_imm           <= id_imm;
            ex_rs1_addr      <= id_rs1_addr;
            ex_rs2_addr      <= id_rs2_addr;
            ex_rd_addr       <= id_rd_addr;
            ex_funct3        <= id_funct3;
            ex_reg_write     <= id_reg_write;
            ex_mem_read      <= id_mem_read;
            ex_mem_write     <= id_mem_write;
            ex_is_branch     <= id_is_branch;
            ex_is_jal        <= id_is_jal;
            ex_is_jalr       <= id_is_jalr;
            ex_alu_src_a_pc  <= id_alu_src_a_pc;
            ex_alu_src_b_imm <= id_alu_src_b_imm;
            ex_wb_sel        <= id_wb_sel;
            ex_alu_op        <= id_alu_op;
            ex_pred_taken    <= id_pred_taken_in;
            ex_pred_target   <= id_pred_target_in;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            mem_pc_plus4   <= 32'd0;
            mem_alu_result <= 32'd0;
            mem_store_data <= 32'd0;
            mem_rd_addr    <= 5'd0;
            mem_funct3     <= 3'd0;
            mem_reg_write  <= 1'b0;
            mem_mem_read   <= 1'b0;
            mem_mem_write  <= 1'b0;
            mem_wb_sel     <= 2'd0;
        end else if (!ex_mem_stall) begin
            mem_pc_plus4   <= ex_pc_plus4;
            mem_alu_result <= ex_alu_result;
            mem_store_data <= ex_store_data;
            mem_rd_addr    <= ex_rd_addr_in;
            mem_funct3     <= ex_funct3_in;
            mem_reg_write  <= ex_reg_write_in;
            mem_mem_read   <= ex_mem_read_in;
            mem_mem_write  <= ex_mem_write_in;
            mem_wb_sel     <= ex_wb_sel_in;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            wb_pc_plus4   <= 32'd0;
            wb_alu_result <= 32'd0;
            wb_load_data  <= 32'd0;
            wb_rd_addr    <= 5'd0;
            wb_reg_write  <= 1'b0;
            wb_wb_sel     <= 2'd0;
        end else if (!mem_wb_stall) begin
            wb_pc_plus4   <= mem_pc_plus4_in;
            wb_alu_result <= mem_alu_result_in;
            wb_load_data  <= mem_load_data;
            wb_rd_addr    <= mem_rd_addr_in;
            wb_reg_write  <= mem_reg_write_in;
            wb_wb_sel     <= mem_wb_sel_in;
        end
    end

endmodule
