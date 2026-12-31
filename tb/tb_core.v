`timescale 1ns/1ps

module tb_core;

    reg         clk;
    reg         rst_n;

    wire [31:0] imem_addr;
    wire [31:0] imem_rdata;

    wire        dmem_wen;
    wire        dmem_ren;
    wire [31:0] dmem_addr;
    wire [31:0] dmem_wdata;
    wire [3:0]  dmem_wstrb;
    wire [31:0] dmem_rdata;

    wire        apb_req;
    wire        apb_write;
    wire [31:0] apb_addr;
    wire [31:0] apb_wdata;
    wire [3:0]  apb_wstrb;
    reg  [31:0] apb_rdata;
    reg         apb_done;

    wire [31:0] bp_if_pc;
    wire        bp_ex_update_en;
    wire [31:0] bp_ex_pc;
    wire        bp_ex_actual_taken;
    wire [31:0] bp_ex_actual_target;
    wire        dbg_ex_mispredict;
    wire        dbg_apb_stall;

    integer     err_cnt;
    integer     jalr_bp_update_err;
    integer     stall_bp_update_err;
    integer     mispredict_cnt;
    integer     cycle_cnt;
    reg         saw_apb_stall;

    imem_rom u_imem (
        .addr  (imem_addr),
        .rdata (imem_rdata)
    );

    dmem_ram u_dmem (
        .clk   (clk),
        .wen   (dmem_wen),
        .ren   (dmem_ren),
        .addr  (dmem_addr),
        .wdata (dmem_wdata),
        .wstrb (dmem_wstrb),
        .rdata (dmem_rdata)
    );

    riscv_core u_core (
        .clk                 (clk),
        .rst_n               (rst_n),
        .imem_addr           (imem_addr),
        .imem_rdata          (imem_rdata),
        .dmem_wen            (dmem_wen),
        .dmem_ren            (dmem_ren),
        .dmem_addr           (dmem_addr),
        .dmem_wdata          (dmem_wdata),
        .dmem_wstrb          (dmem_wstrb),
        .dmem_rdata          (dmem_rdata),
        .apb_req             (apb_req),
        .apb_write           (apb_write),
        .apb_addr            (apb_addr),
        .apb_wdata           (apb_wdata),
        .apb_wstrb           (apb_wstrb),
        .apb_rdata           (apb_rdata),
        .apb_done            (apb_done),
        .bp_if_pc            (bp_if_pc),
        .bp_pred_taken       (1'b0),
        .bp_pred_target      (32'd0),
        .bp_ex_update_en     (bp_ex_update_en),
        .bp_ex_pc            (bp_ex_pc),
        .bp_ex_actual_taken  (bp_ex_actual_taken),
        .bp_ex_actual_target (bp_ex_actual_target),
        .dbg_ex_mispredict   (dbg_ex_mispredict),
        .dbg_apb_stall       (dbg_apb_stall)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    reg [1:0] apb_wait_cnt;
    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            apb_wait_cnt <= 2'd0;
            apb_done     <= 1'b0;
            apb_rdata    <= 32'd0;
        end else begin
            apb_done <= 1'b0;
            if (apb_req && !apb_done) begin
                if (apb_wait_cnt == 2'd2) begin
                    apb_done     <= 1'b1;
                    apb_rdata    <= 32'hA5A5_5A5A;
                    apb_wait_cnt <= 2'd0;
                end else begin
                    apb_wait_cnt <= apb_wait_cnt + 2'd1;
                end
            end else begin
                apb_wait_cnt <= 2'd0;
            end
        end
    end

    always @(posedge clk) begin
        if (rst_n) begin
            cycle_cnt <= cycle_cnt + 1;
            if (dbg_ex_mispredict && !dbg_apb_stall) begin
                mispredict_cnt <= mispredict_cnt + 1;
            end
            if (dbg_apb_stall) begin
                saw_apb_stall <= 1'b1;
                if (bp_ex_update_en) begin
                    $display("[FAIL] apb_stall=1 期間 bp_ex_update_en 不應為 1! pc=%h", bp_ex_pc);
                    stall_bp_update_err <= stall_bp_update_err + 1;
                end
            end

            if (bp_ex_pc == 32'h0000_0050 && bp_ex_update_en) begin
                $display("[FAIL] JALR (pc=0x50) 不應拉高 bp_ex_update_en!");
                jalr_bp_update_err <= jalr_bp_update_err + 1;
            end
        end
    end

    task load_program;
        begin

            u_imem.mem[0]  = 32'h000100b7;

            u_imem.mem[1]  = 32'h00a00113;

            u_imem.mem[2]  = 32'h00000193;

            u_imem.mem[3]  = 32'h002181b3;

            u_imem.mem[4]  = 32'hfff10113;

            u_imem.mem[5]  = 32'hfe011ce3;

            u_imem.mem[6]  = 32'h0030a023;

            u_imem.mem[7]  = 32'h0000a203;

            u_imem.mem[8]  = 32'h00520293;

            u_imem.mem[9]  = 32'h0050a223;

            u_imem.mem[10] = 32'h0ab00313;

            u_imem.mem[11] = 32'h00608423;

            u_imem.mem[12] = 32'h0080c383;

            u_imem.mem[13] = 32'h00808403;

            u_imem.mem[14] = 32'h0140056f;

            u_imem.mem[15] = 32'h05500593;

            u_imem.mem[16] = 32'h40000637;

            u_imem.mem[17] = 32'h00062683;

            u_imem.mem[18] = 32'h0000006f;

            u_imem.mem[19] = 32'h03300713;

            u_imem.mem[20] = 32'h00050067;
        end
    endtask

    task check_reg;
        input [4:0]  idx;
        input [31:0] expected;
        input [127:0] name;
        reg [31:0] actual;
        begin
            actual = u_core.u_id.u_regfile.regs[idx];
            if (actual !== expected) begin
                $display("[FAIL] %0s (x%0d): got 0x%08h, expected 0x%08h", name, idx, actual, expected);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s (x%0d) = 0x%08h", name, idx, actual);
            end
        end
    endtask

    initial begin
        err_cnt             = 0;
        jalr_bp_update_err  = 0;
        stall_bp_update_err = 0;
        mispredict_cnt      = 0;
        cycle_cnt           = 0;
        saw_apb_stall       = 1'b0;

        load_program();

        rst_n = 1'b0;
        repeat (3) @(posedge clk);
        rst_n = 1'b1;

        repeat (120) @(posedge clk);

        $display("===== Step 1 tb_core 驗證結果 =====");
        check_reg(5'd3,  32'd55,           "LOOP_SUM");
        check_reg(5'd4,  32'd55,           "LW_RESULT");
        check_reg(5'd5,  32'd60,           "LOAD_USE_ADD");
        check_reg(5'd7,  32'h0000_00AB,    "LBU_RESULT");
        check_reg(5'd8,  32'hFFFF_FFAB,    "LB_RESULT");
        check_reg(5'd10, 32'h0000_003C,    "JAL_LINK");
        check_reg(5'd11, 32'h0000_0055,    "JALR_RET");
        check_reg(5'd13, 32'hA5A5_5A5A,    "APB_LOAD");
        check_reg(5'd14, 32'h0000_0033,    "SUB_MARK");

        if (u_dmem.mem[0] !== 32'd55) begin
            $display("[FAIL] DMEM[0]: got %0d, expected 55", u_dmem.mem[0]);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] DMEM[0] = 55");
        end

        if (u_dmem.mem[1] !== 32'd60) begin
            $display("[FAIL] DMEM[1]: got %0d, expected 60", u_dmem.mem[1]);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] DMEM[1] = 60");
        end

        if (!saw_apb_stall) begin
            $display("[FAIL] 未觀測到 apb_stall!");
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] 已觸發 apb_stall 且期間 bp_ex_update_en 皆被遮罩");
        end

        err_cnt = err_cnt + jalr_bp_update_err + stall_bp_update_err;
        $display("總計 mispredict/redirect 次數 = %0d", mispredict_cnt);

        if (err_cnt == 0) begin
            $display(">>> Step 1 tb_core 全部 PASS! <<<");
        end else begin
            $display(">>> Step 1 tb_core 失敗，錯誤數 = %0d <<<", err_cnt);
        end
        $finish;
    end

endmodule
