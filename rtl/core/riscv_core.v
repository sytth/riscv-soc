module riscv_core (
    input  wire        clk,
    input  wire        rst_n,

    output wire [31:0] imem_addr,
    input  wire [31:0] imem_rdata,

    output wire        dmem_wen,
    output wire        dmem_ren,
    output wire [31:0] dmem_addr,
    output wire [31:0] dmem_wdata,
    output wire [3:0]  dmem_wstrb,
    input  wire [31:0] dmem_rdata,

    output wire        apb_req,
    output wire        apb_write,
    output wire [31:0] apb_addr,
    output wire [31:0] apb_wdata,
    output wire [3:0]  apb_wstrb,
    input  wire [31:0] apb_rdata,
    input  wire        apb_done,

    output wire [31:0] bp_if_pc,
    input  wire        bp_pred_taken,
    input  wire [31:0] bp_pred_target,
    output wire        bp_ex_update_en,
    output wire [31:0] bp_ex_pc,
    output wire        bp_ex_actual_taken,
    output wire [31:0] bp_ex_actual_target,

    output wire        dbg_ex_mispredict,
    output wire        dbg_apb_stall
);

    wire [1:0]  forward_a;
    wire [1:0]  forward_b;
    wire        pc_stall;
    wire        if_id_stall;
    wire        id_ex_stall;
    wire        ex_mem_stall;
    wire        mem_wb_stall;
    wire        if_id_flush;
    wire        id_ex_flush;
    wire        apb_stall;

    wire [31:0] if_pc;
    wire [31:0] if_inst;

    wire [31:0] id_pc;
    wire [31:0] id_inst;
    wire        id_pred_taken;
    wire [31:0] id_pred_target;

    wire [4:0]  id_rs1_addr;
    wire [4:0]  id_rs2_addr;
    wire [4:0]  id_rd_addr;
    wire [2:0]  id_funct3;
    wire [31:0] id_rs1_data;
    wire [31:0] id_rs2_data;
    wire [31:0] id_imm;
    wire        id_reg_write;
    wire        id_mem_read;
    wire        id_mem_write;
    wire        id_is_branch;
    wire        id_is_jal;
    wire        id_is_jalr;
    wire        id_alu_src_a_pc;
    wire        id_alu_src_b_imm;
    wire [1:0]  id_wb_sel;
    wire [3:0]  id_alu_op;

    wire [31:0] ex_pc;
    wire [31:0] ex_rs1_data;
    wire [31:0] ex_rs2_data;
    wire [31:0] ex_imm;
    wire [4:0]  ex_rs1_addr;
    wire [4:0]  ex_rs2_addr;
    wire [4:0]  ex_rd_addr;
    wire [2:0]  ex_funct3;
    wire        ex_reg_write;
    wire        ex_mem_read;
    wire        ex_mem_write;
    wire        ex_is_branch;
    wire        ex_is_jal;
    wire        ex_is_jalr;
    wire        ex_alu_src_a_pc;
    wire        ex_alu_src_b_imm;
    wire [1:0]  ex_wb_sel;
    wire [3:0]  ex_alu_op;
    wire        ex_pred_taken;
    wire [31:0] ex_pred_target;

    wire [31:0] ex_pc_plus4;
    wire [31:0] ex_alu_result;
    wire [31:0] ex_store_data;
    wire        ex_mispredict;
    wire [31:0] ex_correct_pc;
    wire        ex_update_en;
    wire [31:0] ex_actual_target;
    wire        ex_actual_taken;

    wire [31:0] mem_pc_plus4;
    wire [31:0] mem_alu_result;
    wire [31:0] mem_store_data;
    wire [4:0]  mem_rd_addr;
    wire [2:0]  mem_funct3;
    wire        mem_reg_write;
    wire        mem_mem_read;
    wire        mem_mem_write;
    wire [1:0]  mem_wb_sel;
    wire [31:0] mem_fwd_data;

    wire [31:0] mem_load_data;

    wire [31:0] wb_pc_plus4;
    wire [31:0] wb_alu_result;
    wire [31:0] wb_load_data;
    wire [4:0]  wb_rd_addr;
    wire        wb_reg_write;
    wire [1:0]  wb_wb_sel;

    wire [31:0] wb_wdata;

    assign mem_fwd_data = (mem_wb_sel == 2'd2) ? mem_pc_plus4 : mem_alu_result;

    assign bp_if_pc            = if_pc;
    assign bp_ex_update_en     = ex_update_en;
    assign bp_ex_pc            = ex_pc;
    assign bp_ex_actual_taken  = ex_actual_taken;
    assign bp_ex_actual_target = ex_actual_target;

    assign dbg_ex_mispredict = ex_mispredict;
    assign dbg_apb_stall     = apb_stall;

    if_stage u_if (
        .clk           (clk),
        .rst_n         (rst_n),
        .pc_stall      (pc_stall),
        .pred_taken    (bp_pred_taken),
        .pred_target   (bp_pred_target),
        .ex_mispredict (ex_mispredict),
        .ex_correct_pc (ex_correct_pc),
        .imem_addr     (imem_addr),
        .imem_rdata    (imem_rdata),
        .if_pc         (if_pc),
        .if_inst       (if_inst)
    );

    id_stage u_id (
        .clk           (clk),
        .rst_n         (rst_n),
        .id_inst       (id_inst),
        .wb_wen        (wb_reg_write),
        .wb_rd_addr    (wb_rd_addr),
        .wb_rd_data    (wb_wdata),
        .rs1_addr      (id_rs1_addr),
        .rs2_addr      (id_rs2_addr),
        .rd_addr       (id_rd_addr),
        .funct3        (id_funct3),
        .rs1_data      (id_rs1_data),
        .rs2_data      (id_rs2_data),
        .imm           (id_imm),
        .reg_write     (id_reg_write),
        .mem_read      (id_mem_read),
        .mem_write     (id_mem_write),
        .is_branch     (id_is_branch),
        .is_jal        (id_is_jal),
        .is_jalr       (id_is_jalr),
        .alu_src_a_pc  (id_alu_src_a_pc),
        .alu_src_b_imm (id_alu_src_b_imm),
        .wb_sel        (id_wb_sel),
        .alu_op        (id_alu_op)
    );

    ex_stage u_ex (
        .ex_pc            (ex_pc),
        .ex_rs1_data      (ex_rs1_data),
        .ex_rs2_data      (ex_rs2_data),
        .ex_imm           (ex_imm),
        .ex_funct3        (ex_funct3),
        .ex_is_branch     (ex_is_branch),
        .ex_is_jal        (ex_is_jal),
        .ex_is_jalr       (ex_is_jalr),
        .ex_alu_src_a_pc  (ex_alu_src_a_pc),
        .ex_alu_src_b_imm (ex_alu_src_b_imm),
        .ex_alu_op        (ex_alu_op),
        .ex_pred_taken    (ex_pred_taken),
        .ex_pred_target   (ex_pred_target),
        .forward_a        (forward_a),
        .forward_b        (forward_b),
        .mem_fwd_data     (mem_fwd_data),
        .wb_fwd_data      (wb_wdata),
        .apb_stall        (apb_stall),
        .ex_pc_plus4      (ex_pc_plus4),
        .ex_alu_result    (ex_alu_result),
        .ex_store_data    (ex_store_data),
        .ex_mispredict    (ex_mispredict),
        .ex_correct_pc    (ex_correct_pc),
        .ex_update_en     (ex_update_en),
        .ex_actual_target (ex_actual_target),
        .ex_actual_taken  (ex_actual_taken)
    );

    mem_stage u_mem (
        .mem_alu_result (mem_alu_result),
        .mem_store_data (mem_store_data),
        .mem_funct3     (mem_funct3),
        .mem_mem_read   (mem_mem_read),
        .mem_mem_write  (mem_mem_write),
        .dmem_wen       (dmem_wen),
        .dmem_ren       (dmem_ren),
        .dmem_addr      (dmem_addr),
        .dmem_wdata     (dmem_wdata),
        .dmem_wstrb     (dmem_wstrb),
        .dmem_rdata     (dmem_rdata),
        .apb_req        (apb_req),
        .apb_write      (apb_write),
        .apb_addr       (apb_addr),
        .apb_wdata      (apb_wdata),
        .apb_wstrb      (apb_wstrb),
        .apb_rdata      (apb_rdata),
        .apb_done       (apb_done),
        .apb_stall      (apb_stall),
        .mem_load_data  (mem_load_data)
    );

    wb_stage u_wb (
        .wb_pc_plus4   (wb_pc_plus4),
        .wb_alu_result (wb_alu_result),
        .wb_load_data  (wb_load_data),
        .wb_wb_sel     (wb_wb_sel),
        .wb_wdata      (wb_wdata)
    );

    pipeline_regs u_pipeline_regs (
        .clk               (clk),
        .rst_n             (rst_n),
        .if_id_stall       (if_id_stall),
        .if_id_flush       (if_id_flush),
        .id_ex_stall       (id_ex_stall),
        .id_ex_flush       (id_ex_flush),
        .ex_mem_stall      (ex_mem_stall),
        .mem_wb_stall      (mem_wb_stall),
        .if_pc             (if_pc),
        .if_inst           (if_inst),
        .if_pred_taken     (bp_pred_taken),
        .if_pred_target    (bp_pred_target),
        .id_pc             (id_pc),
        .id_inst           (id_inst),
        .id_pred_taken     (id_pred_taken),
        .id_pred_target    (id_pred_target),
        .id_pc_in          (id_pc),
        .id_rs1_data       (id_rs1_data),
        .id_rs2_data       (id_rs2_data),
        .id_imm            (id_imm),
        .id_rs1_addr       (id_rs1_addr),
        .id_rs2_addr       (id_rs2_addr),
        .id_rd_addr        (id_rd_addr),
        .id_funct3         (id_funct3),
        .id_reg_write      (id_reg_write),
        .id_mem_read       (id_mem_read),
        .id_mem_write      (id_mem_write),
        .id_is_branch      (id_is_branch),
        .id_is_jal         (id_is_jal),
        .id_is_jalr        (id_is_jalr),
        .id_alu_src_a_pc   (id_alu_src_a_pc),
        .id_alu_src_b_imm  (id_alu_src_b_imm),
        .id_wb_sel         (id_wb_sel),
        .id_alu_op         (id_alu_op),
        .id_pred_taken_in  (id_pred_taken),
        .id_pred_target_in (id_pred_target),
        .ex_pc             (ex_pc),
        .ex_rs1_data       (ex_rs1_data),
        .ex_rs2_data       (ex_rs2_data),
        .ex_imm            (ex_imm),
        .ex_rs1_addr       (ex_rs1_addr),
        .ex_rs2_addr       (ex_rs2_addr),
        .ex_rd_addr        (ex_rd_addr),
        .ex_funct3         (ex_funct3),
        .ex_reg_write      (ex_reg_write),
        .ex_mem_read       (ex_mem_read),
        .ex_mem_write      (ex_mem_write),
        .ex_is_branch      (ex_is_branch),
        .ex_is_jal         (ex_is_jal),
        .ex_is_jalr        (ex_is_jalr),
        .ex_alu_src_a_pc   (ex_alu_src_a_pc),
        .ex_alu_src_b_imm  (ex_alu_src_b_imm),
        .ex_wb_sel         (ex_wb_sel),
        .ex_alu_op         (ex_alu_op),
        .ex_pred_taken     (ex_pred_taken),
        .ex_pred_target    (ex_pred_target),
        .ex_pc_plus4       (ex_pc_plus4),
        .ex_alu_result     (ex_alu_result),
        .ex_store_data     (ex_store_data),
        .ex_rd_addr_in     (ex_rd_addr),
        .ex_funct3_in      (ex_funct3),
        .ex_reg_write_in   (ex_reg_write),
        .ex_mem_read_in    (ex_mem_read),
        .ex_mem_write_in   (ex_mem_write),
        .ex_wb_sel_in      (ex_wb_sel),
        .mem_pc_plus4      (mem_pc_plus4),
        .mem_alu_result    (mem_alu_result),
        .mem_store_data    (mem_store_data),
        .mem_rd_addr       (mem_rd_addr),
        .mem_funct3        (mem_funct3),
        .mem_reg_write     (mem_reg_write),
        .mem_mem_read      (mem_mem_read),
        .mem_mem_write     (mem_mem_write),
        .mem_wb_sel        (mem_wb_sel),
        .mem_pc_plus4_in   (mem_pc_plus4),
        .mem_alu_result_in (mem_alu_result),
        .mem_load_data     (mem_load_data),
        .mem_rd_addr_in    (mem_rd_addr),
        .mem_reg_write_in  (mem_reg_write),
        .mem_wb_sel_in     (mem_wb_sel),
        .wb_pc_plus4       (wb_pc_plus4),
        .wb_alu_result     (wb_alu_result),
        .wb_load_data      (wb_load_data),
        .wb_rd_addr        (wb_rd_addr),
        .wb_reg_write      (wb_reg_write),
        .wb_wb_sel         (wb_wb_sel)
    );

    hazard_forwarding u_hazard_forwarding (
        .id_rs1_addr   (id_rs1_addr),
        .id_rs2_addr   (id_rs2_addr),
        .ex_rs1_addr   (ex_rs1_addr),
        .ex_rs2_addr   (ex_rs2_addr),
        .ex_rd_addr    (ex_rd_addr),
        .ex_mem_read   (ex_mem_read),
        .mem_reg_write (mem_reg_write),
        .mem_rd_addr   (mem_rd_addr),
        .wb_reg_write  (wb_reg_write),
        .wb_rd_addr    (wb_rd_addr),
        .ex_mispredict (ex_mispredict),
        .apb_stall     (apb_stall),
        .forward_a     (forward_a),
        .forward_b     (forward_b),
        .pc_stall      (pc_stall),
        .if_id_stall   (if_id_stall),
        .id_ex_stall   (id_ex_stall),
        .ex_mem_stall  (ex_mem_stall),
        .mem_wb_stall  (mem_wb_stall),
        .if_id_flush   (if_id_flush),
        .id_ex_flush   (id_ex_flush)
    );

endmodule
