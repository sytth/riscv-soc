module if_stage (
    input  wire        clk,
    input  wire        rst_n,
    input  wire        pc_stall,

    input  wire        pred_taken,
    input  wire [31:0] pred_target,

    input  wire        ex_mispredict,
    input  wire [31:0] ex_correct_pc,

    output wire [31:0] imem_addr,
    input  wire [31:0] imem_rdata,

    output reg  [31:0] if_pc,
    output wire [31:0] if_inst
);

    wire [31:0] pc_plus4;
    reg  [31:0] next_pc;

    assign pc_plus4  = if_pc + 32'd4;
    assign imem_addr = if_pc;
    assign if_inst   = imem_rdata;

    always @(*) begin
        if (ex_mispredict && !pc_stall) begin
            next_pc = ex_correct_pc;
        end else if (pc_stall) begin
            next_pc = if_pc;
        end else if (pred_taken) begin
            next_pc = pred_target;
        end else begin
            next_pc = pc_plus4;
        end
    end

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            if_pc <= 32'h0000_0000;
        end else if (!pc_stall) begin
            if_pc <= next_pc;
        end
    end

endmodule
