`timescale 1ns/1ps

module tb_branch_predictor;

    reg         clk;
    reg         rst_n;
    reg  [31:0] if_pc;
    wire        pred_taken;
    wire [31:0] pred_target;
    reg         ex_update_en;
    reg  [31:0] ex_pc;
    reg         ex_actual_taken;
    reg  [31:0] ex_actual_target;

    integer err_cnt;

    branch_predictor dut (
        .clk              (clk),
        .rst_n            (rst_n),
        .if_pc            (if_pc),
        .pred_taken       (pred_taken),
        .pred_target      (pred_target),
        .ex_update_en     (ex_update_en),
        .ex_pc            (ex_pc),
        .ex_actual_taken  (ex_actual_taken),
        .ex_actual_target (ex_actual_target)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task check_pred;
        input        exp_taken;
        input [31:0] exp_target;
        input [127:0] name;
        begin
            #1;
            if (pred_taken !== exp_taken || (exp_taken && pred_target !== exp_target)) begin
                $display("[FAIL] %0s: got taken=%b target=0x%08h, exp taken=%b target=0x%08h",
                         name, pred_taken, pred_target, exp_taken, exp_target);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s: taken=%b target=0x%08h", name, pred_taken, pred_target);
            end
        end
    endtask

    task update_bp;
        input [31:0] pc;
        input        taken;
        input [31:0] target;
        begin
            @(negedge clk);
            ex_update_en     = 1'b1;
            ex_pc            = pc;
            ex_actual_taken  = taken;
            ex_actual_target = target;
            @(posedge clk);
            #1;
            ex_update_en     = 1'b0;
        end
    endtask

    initial begin
        err_cnt          = 0;
        rst_n            = 1'b0;
        if_pc            = 32'h0000_0014;
        ex_update_en     = 1'b0;
        ex_pc            = 32'd0;
        ex_actual_taken  = 1'b0;
        ex_actual_target = 32'd0;

        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        check_pred(1'b0, 32'd0, "COLD_MISS");

        update_bp(32'h0000_0014, 1'b1, 32'h0000_000C);
        check_pred(1'b1, 32'h0000_000C, "FIRST_TAKEN_WT");

        update_bp(32'h0000_0014, 1'b1, 32'h0000_000C);
        check_pred(1'b1, 32'h0000_000C, "SECOND_TAKEN_ST");

        update_bp(32'h0000_0014, 1'b1, 32'h0000_000C);
        check_pred(1'b1, 32'h0000_000C, "SATURATED_ST");

        if_pc = 32'h0000_0114;
        check_pred(1'b0, 32'd0, "TAG_ALIAS_MISS");

        if_pc = 32'h0000_0014;
        update_bp(32'h0000_0014, 1'b0, 32'h0000_000C);
        check_pred(1'b1, 32'h0000_000C, "ONE_MISS_ST_TO_WT");

        update_bp(32'h0000_0014, 1'b0, 32'h0000_000C);
        check_pred(1'b0, 32'd0, "TWO_MISS_WT_TO_WN");

        update_bp(32'h0000_0014, 1'b0, 32'h0000_000C);
        check_pred(1'b0, 32'd0, "THREE_MISS_SN");

        update_bp(32'h0000_0014, 1'b0, 32'h0000_000C);
        check_pred(1'b0, 32'd0, "SATURATED_SN");

        if (err_cnt == 0) begin
            $display(">>> Step 2 tb_branch_predictor 全部 PASS! <<<");
        end else begin
            $display(">>> Step 2 tb_branch_predictor 失敗，錯誤數 = %0d <<<", err_cnt);
        end
        $finish;
    end

endmodule
