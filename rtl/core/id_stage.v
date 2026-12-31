module id_stage (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] id_inst,

    input  wire        wb_wen,
    input  wire [4:0]  wb_rd_addr,
    input  wire [31:0] wb_rd_data,

    output wire [4:0]  rs1_addr,
    output wire [4:0]  rs2_addr,
    output wire [4:0]  rd_addr,
    output wire [2:0]  funct3,
    output wire [31:0] rs1_data,
    output wire [31:0] rs2_data,
    output wire [31:0] imm,
    output wire        reg_write,
    output wire        mem_read,
    output wire        mem_write,
    output wire        is_branch,
    output wire        is_jal,
    output wire        is_jalr,
    output wire        alu_src_a_pc,
    output wire        alu_src_b_imm,
    output wire [1:0]  wb_sel,
    output wire [3:0]  alu_op
);

    wire [6:0] opcode;
    wire       funct7_5;

    assign opcode   = id_inst[6:0];
    assign rd_addr  = id_inst[11:7];
    assign funct3   = id_inst[14:12];
    assign rs1_addr = id_inst[19:15];
    assign rs2_addr = id_inst[24:20];
    assign funct7_5 = id_inst[30];

    control_unit u_control_unit (
        .opcode        (opcode),
        .funct3        (funct3),
        .funct7_5      (funct7_5),
        .reg_write     (reg_write),
        .mem_read      (mem_read),
        .mem_write     (mem_write),
        .is_branch     (is_branch),
        .is_jal        (is_jal),
        .is_jalr       (is_jalr),
        .alu_src_a_pc  (alu_src_a_pc),
        .alu_src_b_imm (alu_src_b_imm),
        .wb_sel        (wb_sel),
        .alu_op        (alu_op)
    );

    regfile u_regfile (
        .clk        (clk),
        .rst_n      (rst_n),
        .rs1_addr   (rs1_addr),
        .rs2_addr   (rs2_addr),
        .rs1_data   (rs1_data),
        .rs2_data   (rs2_data),
        .wb_wen     (wb_wen),
        .wb_rd_addr (wb_rd_addr),
        .wb_rd_data (wb_rd_data)
    );

    imm_gen u_imm_gen (
        .inst (id_inst),
        .imm  (imm)
    );

endmodule
