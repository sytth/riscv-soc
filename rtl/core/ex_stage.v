module ex_stage (

    input  wire [31:0] ex_pc,
    input  wire [31:0] ex_rs1_data,
    input  wire [31:0] ex_rs2_data,
    input  wire [31:0] ex_imm,
    input  wire [2:0]  ex_funct3,
    input  wire        ex_is_branch,
    input  wire        ex_is_jal,
    input  wire        ex_is_jalr,
    input  wire        ex_alu_src_a_pc,
    input  wire        ex_alu_src_b_imm,
    input  wire [3:0]  ex_alu_op,
    input  wire        ex_pred_taken,
    input  wire [31:0] ex_pred_target,

    input  wire [1:0]  forward_a,
    input  wire [1:0]  forward_b,
    input  wire [31:0] mem_fwd_data,
    input  wire [31:0] wb_fwd_data,

    input  wire        apb_stall,

    output wire [31:0] ex_pc_plus4,
    output wire [31:0] ex_alu_result,
    output wire [31:0] ex_store_data,

    output wire        ex_mispredict,
    output wire [31:0] ex_correct_pc,

    output wire        ex_update_en,
    output wire [31:0] ex_actual_target,
    output wire        ex_actual_taken
);

    reg  [31:0] fwd_rs1;
    reg  [31:0] fwd_rs2;
    wire [31:0] alu_op_a;
    wire [31:0] alu_op_b;
    reg         branch_cond_taken;
    wire [31:0] branch_jal_target;
    wire [31:0] jalr_target;
    wire        is_ctrl_flow;

    assign ex_pc_plus4 = ex_pc + 32'd4;

    always @(*) begin
        case (forward_a)
            2'b01:   fwd_rs1 = mem_fwd_data;
            2'b10:   fwd_rs1 = wb_fwd_data;
            default: fwd_rs1 = ex_rs1_data;
        endcase
    end

    always @(*) begin
        case (forward_b)
            2'b01:   fwd_rs2 = mem_fwd_data;
            2'b10:   fwd_rs2 = wb_fwd_data;
            default: fwd_rs2 = ex_rs2_data;
        endcase
    end

    assign alu_op_a      = ex_alu_src_a_pc  ? ex_pc  : fwd_rs1;
    assign alu_op_b      = ex_alu_src_b_imm ? ex_imm : fwd_rs2;
    assign ex_store_data = fwd_rs2;

    alu u_alu (
        .op_a       (alu_op_a),
        .op_b       (alu_op_b),
        .alu_op     (ex_alu_op),
        .alu_result (ex_alu_result)
    );

    always @(*) begin
        case (ex_funct3)
            3'b000: branch_cond_taken = (fwd_rs1 == fwd_rs2);
            3'b001: branch_cond_taken = (fwd_rs1 != fwd_rs2);
            3'b100: branch_cond_taken = ($signed(fwd_rs1) < $signed(fwd_rs2));
            3'b101: branch_cond_taken = ($signed(fwd_rs1) >= $signed(fwd_rs2));
            3'b110: branch_cond_taken = (fwd_rs1 < fwd_rs2);
            3'b111: branch_cond_taken = (fwd_rs1 >= fwd_rs2);
            default: branch_cond_taken = 1'b0;
        endcase
    end

    assign branch_jal_target = ex_pc + ex_imm;
    assign jalr_target       = (fwd_rs1 + ex_imm) & 32'hFFFF_FFFE;

    assign is_ctrl_flow      = ex_is_branch || ex_is_jal || ex_is_jalr;
    assign ex_actual_taken   = (ex_is_branch && branch_cond_taken) || ex_is_jal || ex_is_jalr;
    assign ex_actual_target  = ex_is_jalr ? jalr_target : branch_jal_target;
    assign ex_correct_pc     = ex_actual_taken ? ex_actual_target : ex_pc_plus4;

    assign ex_mispredict = is_ctrl_flow && (
                               (ex_actual_taken != ex_pred_taken) ||
                               (ex_actual_taken && (ex_actual_target != ex_pred_target))
                           );

    assign ex_update_en = (ex_is_branch || ex_is_jal) && (!apb_stall);

endmodule
