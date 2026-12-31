module control_unit (
    input  wire [6:0] opcode,
    input  wire [2:0] funct3,
    input  wire       funct7_5,
    output reg        reg_write,
    output reg        mem_read,
    output reg        mem_write,
    output reg        is_branch,
    output reg        is_jal,
    output reg        is_jalr,
    output reg        alu_src_a_pc,
    output reg        alu_src_b_imm,
    output reg [1:0]  wb_sel,
    output reg [3:0]  alu_op
);

    localparam ALU_ADD  = 4'd0;
    localparam ALU_SUB  = 4'd1;
    localparam ALU_SLL  = 4'd2;
    localparam ALU_SLT  = 4'd3;
    localparam ALU_SLTU = 4'd4;
    localparam ALU_XOR  = 4'd5;
    localparam ALU_SRL  = 4'd6;
    localparam ALU_SRA  = 4'd7;
    localparam ALU_OR   = 4'd8;
    localparam ALU_AND  = 4'd9;
    localparam ALU_PASS = 4'd10;

    localparam WB_ALU = 2'd0;
    localparam WB_MEM = 2'd1;
    localparam WB_PC4 = 2'd2;

    always @(*) begin

        reg_write     = 1'b0;
        mem_read      = 1'b0;
        mem_write     = 1'b0;
        is_branch     = 1'b0;
        is_jal        = 1'b0;
        is_jalr       = 1'b0;
        alu_src_a_pc  = 1'b0;
        alu_src_b_imm = 1'b0;
        wb_sel        = WB_ALU;
        alu_op        = ALU_ADD;

        case (opcode)

            7'b0110111: begin
                reg_write     = 1'b1;
                alu_src_b_imm = 1'b1;
                alu_op        = ALU_PASS;
            end

            7'b0010111: begin
                reg_write     = 1'b1;
                alu_src_a_pc  = 1'b1;
                alu_src_b_imm = 1'b1;
                alu_op        = ALU_ADD;
            end

            7'b1101111: begin
                reg_write = 1'b1;
                is_jal    = 1'b1;
                wb_sel    = WB_PC4;
            end

            7'b1100111: begin
                reg_write     = 1'b1;
                is_jalr       = 1'b1;
                alu_src_b_imm = 1'b1;
                wb_sel        = WB_PC4;
                alu_op        = ALU_ADD;
            end

            7'b1100011: begin
                is_branch = 1'b1;
            end

            7'b0000011: begin
                reg_write     = 1'b1;
                mem_read      = 1'b1;
                alu_src_b_imm = 1'b1;
                wb_sel        = WB_MEM;
                alu_op        = ALU_ADD;
            end

            7'b0100011: begin
                mem_write     = 1'b1;
                alu_src_b_imm = 1'b1;
                alu_op        = ALU_ADD;
            end

            7'b0010011: begin
                reg_write     = 1'b1;
                alu_src_b_imm = 1'b1;
                case (funct3)
                    3'b000: alu_op = ALU_ADD;
                    3'b010: alu_op = ALU_SLT;
                    3'b011: alu_op = ALU_SLTU;
                    3'b100: alu_op = ALU_XOR;
                    3'b110: alu_op = ALU_OR;
                    3'b111: alu_op = ALU_AND;
                    3'b001: alu_op = ALU_SLL;
                    3'b101: alu_op = funct7_5 ? ALU_SRA : ALU_SRL;
                    default: alu_op = ALU_ADD;
                endcase
            end

            7'b0110011: begin
                reg_write = 1'b1;
                case (funct3)
                    3'b000: alu_op = funct7_5 ? ALU_SUB : ALU_ADD;
                    3'b001: alu_op = ALU_SLL;
                    3'b010: alu_op = ALU_SLT;
                    3'b011: alu_op = ALU_SLTU;
                    3'b100: alu_op = ALU_XOR;
                    3'b101: alu_op = funct7_5 ? ALU_SRA : ALU_SRL;
                    3'b110: alu_op = ALU_OR;
                    3'b111: alu_op = ALU_AND;
                    default: alu_op = ALU_ADD;
                endcase
            end

            default: begin

            end
        endcase
    end

endmodule
