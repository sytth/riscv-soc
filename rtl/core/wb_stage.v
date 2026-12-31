module wb_stage (
    input  wire [31:0] wb_pc_plus4,
    input  wire [31:0] wb_alu_result,
    input  wire [31:0] wb_load_data,
    input  wire [1:0]  wb_wb_sel,
    output reg  [31:0] wb_wdata
);

    localparam WB_ALU = 2'd0;
    localparam WB_MEM = 2'd1;
    localparam WB_PC4 = 2'd2;

    always @(*) begin
        case (wb_wb_sel)
            WB_ALU:  wb_wdata = wb_alu_result;
            WB_MEM:  wb_wdata = wb_load_data;
            WB_PC4:  wb_wdata = wb_pc_plus4;
            default: wb_wdata = wb_alu_result;
        endcase
    end

endmodule
