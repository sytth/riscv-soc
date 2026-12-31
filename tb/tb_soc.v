`timescale 1ns/1ps

module tb_soc;

    reg         clk;
    reg         rst_n;
    reg  [31:0] gpio_in;

    wire [31:0] gpio_out_ws0;
    wire [31:0] gpio_oe_ws0;
    wire        timer_irq_ws0;
    wire        mispred_ws0;
    wire        apb_stall_ws0;
    wire        bp_upd_ws0;
    wire        apb_err_ws0;

    wire [31:0] gpio_out_ws2;
    wire [31:0] gpio_oe_ws2;
    wire        timer_irq_ws2;
    wire        mispred_ws2;
    wire        apb_stall_ws2;
    wire        bp_upd_ws2;
    wire        apb_err_ws2;

    integer err_cnt;
    integer cyc;
    reg     done_ws0;
    reg     done_ws2;

    reg     saw_55_ws0, saw_ff_ws0, saw_aa_ws0;
    reg     saw_55_ws2, saw_ff_ws2, saw_aa_ws2;
    reg     saw_irq_ws0, saw_irq_ws2;
    integer bp_upd_cnt_ws0, mispred_cnt_ws0, stall_cnt_ws0;
    integer bp_upd_cnt_ws2, mispred_cnt_ws2, stall_cnt_ws2;
    integer stall_bp_err_ws0, stall_bp_err_ws2;

    soc_top #(
        .IMEM_HEX          ("/home/sattlite/Project/riscv-soc/sw/test_soc.hex"),
        .GPIO_WAIT_STATES  (0),
        .TIMER_WAIT_STATES (0)
    ) u_soc_ws0 (
        .clk                 (clk),
        .rst_n               (rst_n),
        .gpio_in             (gpio_in),
        .gpio_out            (gpio_out_ws0),
        .gpio_oe             (gpio_oe_ws0),
        .timer_irq           (timer_irq_ws0),
        .dbg_ex_mispredict   (mispred_ws0),
        .dbg_apb_stall       (apb_stall_ws0),
        .dbg_bp_ex_update_en (bp_upd_ws0),
        .dbg_apb_slverr      (apb_err_ws0)
    );

    soc_top #(
        .IMEM_HEX          ("/home/sattlite/Project/riscv-soc/sw/test_soc.hex"),
        .GPIO_WAIT_STATES  (2),
        .TIMER_WAIT_STATES (2)
    ) u_soc_ws2 (
        .clk                 (clk),
        .rst_n               (rst_n),
        .gpio_in             (gpio_in),
        .gpio_out            (gpio_out_ws2),
        .gpio_oe             (gpio_oe_ws2),
        .timer_irq           (timer_irq_ws2),
        .dbg_ex_mispredict   (mispred_ws2),
        .dbg_apb_stall       (apb_stall_ws2),
        .dbg_bp_ex_update_en (bp_upd_ws2),
        .dbg_apb_slverr      (apb_err_ws2)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    always @(posedge clk) begin
        if (rst_n) begin
            cyc <= cyc + 1;

            if (!done_ws0) begin
                if (gpio_out_ws0 == 32'h0000_0055) saw_55_ws0 <= 1'b1;
                if (saw_55_ws0 && gpio_out_ws0 == 32'h0000_00FF) saw_ff_ws0 <= 1'b1;
                if (saw_ff_ws0 && gpio_out_ws0 == 32'h0000_00AA) saw_aa_ws0 <= 1'b1;
                if (timer_irq_ws0) saw_irq_ws0 <= 1'b1;
                if (apb_stall_ws0) begin
                    stall_cnt_ws0 <= stall_cnt_ws0 + 1;
                    if (bp_upd_ws0) stall_bp_err_ws0 <= stall_bp_err_ws0 + 1;
                end else begin
                    if (bp_upd_ws0) begin
                        bp_upd_cnt_ws0 <= bp_upd_cnt_ws0 + 1;
                        if (mispred_ws0) mispred_cnt_ws0 <= mispred_cnt_ws0 + 1;
                    end
                end
                if (u_soc_ws0.u_dmem_ram.mem[4] == 32'hDEAD_BEEF) begin
                    done_ws0 <= 1'b1;
                end
            end

            if (!done_ws2) begin
                if (gpio_out_ws2 == 32'h0000_0055) saw_55_ws2 <= 1'b1;
                if (saw_55_ws2 && gpio_out_ws2 == 32'h0000_00FF) saw_ff_ws2 <= 1'b1;
                if (saw_ff_ws2 && gpio_out_ws2 == 32'h0000_00AA) saw_aa_ws2 <= 1'b1;
                if (timer_irq_ws2) saw_irq_ws2 <= 1'b1;
                if (apb_stall_ws2) begin
                    stall_cnt_ws2 <= stall_cnt_ws2 + 1;
                    if (bp_upd_ws2) stall_bp_err_ws2 <= stall_bp_err_ws2 + 1;
                end else begin
                    if (bp_upd_ws2) begin
                        bp_upd_cnt_ws2 <= bp_upd_cnt_ws2 + 1;
                        if (mispred_ws2) mispred_cnt_ws2 <= mispred_cnt_ws2 + 1;
                    end
                end
                if (u_soc_ws2.u_dmem_ram.mem[4] == 32'hDEAD_BEEF) begin
                    done_ws2 <= 1'b1;
                end
            end
        end
    end

    task check_word;
        input [31:0]  actual;
        input [31:0]  expected;
        input [127:0] name;
        begin
            if (actual !== expected) begin
                $display("[FAIL] %0s: got 0x%08h, exp 0x%08h", name, actual, expected);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s = 0x%08h", name, actual);
            end
        end
    endtask

    initial begin
        err_cnt          = 0;
        cyc              = 0;
        done_ws0         = 1'b0;
        done_ws2         = 1'b0;
        saw_55_ws0       = 1'b0;
        saw_ff_ws0       = 1'b0;
        saw_aa_ws0       = 1'b0;
        saw_55_ws2       = 1'b0;
        saw_ff_ws2       = 1'b0;
        saw_aa_ws2       = 1'b0;
        saw_irq_ws0      = 1'b0;
        saw_irq_ws2      = 1'b0;
        bp_upd_cnt_ws0   = 0;
        mispred_cnt_ws0  = 0;
        stall_cnt_ws0    = 0;
        bp_upd_cnt_ws2   = 0;
        mispred_cnt_ws2  = 0;
        stall_cnt_ws2    = 0;
        stall_bp_err_ws0 = 0;
        stall_bp_err_ws2 = 0;

        gpio_in = 32'h1234_5678;
        rst_n   = 1'b0;
        repeat (4) @(posedge clk);
        rst_n   = 1'b1;

        while (!(done_ws0 && done_ws2) && cyc < 500) begin
            @(posedge clk);
        end
        repeat (5) @(posedge clk);

        $display("===== Step 5 tb_soc (WAIT_STATES=0) =====");
        check_word(u_soc_ws0.u_dmem_ram.mem[0], 32'd136,        "WS0_LOOP_SUM");
        check_word(u_soc_ws0.u_dmem_ram.mem[1], 32'h0000_00AA,  "WS0_GPIO_OUT_RD");
        check_word(u_soc_ws0.u_dmem_ram.mem[2], 32'h1234_5678,  "WS0_GPIO_IN_RD");
        check_word(u_soc_ws0.u_dmem_ram.mem[3], 32'd0,          "WS0_TMR_CLR");
        check_word(u_soc_ws0.u_dmem_ram.mem[4], 32'hDEAD_BEEF,  "WS0_MAGIC");
        check_word(gpio_oe_ws0,                 32'h0000_00FF,  "WS0_GPIO_OE");
        check_word({31'd0, timer_irq_ws0},      32'd0,          "WS0_IRQ_CLEARED");
        if (!(saw_55_ws0 && saw_ff_ws0 && saw_aa_ws0)) begin
            $display("[FAIL] WS0 GPIO_OUT 序列不完整: 55=%b ff=%b aa=%b", saw_55_ws0, saw_ff_ws0, saw_aa_ws0);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] WS0 GPIO_OUT 依序 0x55 -> 0xFF -> 0xAA");
        end
        if (!saw_irq_ws0) begin
            $display("[FAIL] WS0 未觀測到 timer_irq 拉高");
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] WS0 已觀測到 timer_irq 拉高並清除");
        end
        if (stall_bp_err_ws0 != 0) begin
            $display("[FAIL] WS0 apb_stall 期間 BP 誤更新次數 = %0d", stall_bp_err_ws0);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] WS0 apb_stall 期間 BP 更新完全遮罩");
        end
        $display("[INFO] WS0 BP: 總更新=%0d, mispredict=%0d, 命中率=%0d%%, apb_stall=%0d cycles",
                 bp_upd_cnt_ws0, mispred_cnt_ws0,
                 (bp_upd_cnt_ws0 > 0) ? ((bp_upd_cnt_ws0 - mispred_cnt_ws0) * 100 / bp_upd_cnt_ws0) : 0,
                 stall_cnt_ws0);

        $display("===== Step 5 tb_soc (WAIT_STATES=2) =====");
        check_word(u_soc_ws2.u_dmem_ram.mem[0], 32'd136,        "WS2_LOOP_SUM");
        check_word(u_soc_ws2.u_dmem_ram.mem[1], 32'h0000_00AA,  "WS2_GPIO_OUT_RD");
        check_word(u_soc_ws2.u_dmem_ram.mem[2], 32'h1234_5678,  "WS2_GPIO_IN_RD");
        check_word(u_soc_ws2.u_dmem_ram.mem[3], 32'd0,          "WS2_TMR_CLR");
        check_word(u_soc_ws2.u_dmem_ram.mem[4], 32'hDEAD_BEEF,  "WS2_MAGIC");
        check_word(gpio_oe_ws2,                 32'h0000_00FF,  "WS2_GPIO_OE");
        check_word({31'd0, timer_irq_ws2},      32'd0,          "WS2_IRQ_CLEARED");
        if (!(saw_55_ws2 && saw_ff_ws2 && saw_aa_ws2)) begin
            $display("[FAIL] WS2 GPIO_OUT 序列不完整: 55=%b ff=%b aa=%b", saw_55_ws2, saw_ff_ws2, saw_aa_ws2);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] WS2 GPIO_OUT 依序 0x55 -> 0xFF -> 0xAA");
        end
        if (!saw_irq_ws2) begin
            $display("[FAIL] WS2 未觀測到 timer_irq 拉高");
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] WS2 已觀測到 timer_irq 拉高並清除");
        end
        if (stall_bp_err_ws2 != 0) begin
            $display("[FAIL] WS2 apb_stall 期間 BP 誤更新次數 = %0d", stall_bp_err_ws2);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] WS2 apb_stall 期間 BP 更新完全遮罩");
        end
        if (stall_cnt_ws2 <= stall_cnt_ws0) begin
            $display("[FAIL] WS2 apb_stall cycles (%0d) 應大於 WS0 (%0d)", stall_cnt_ws2, stall_cnt_ws0);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] WS2 apb_stall cycles (%0d) > WS0 (%0d)", stall_cnt_ws2, stall_cnt_ws0);
        end
        $display("[INFO] WS2 BP: 總更新=%0d, mispredict=%0d, 命中率=%0d%%, apb_stall=%0d cycles",
                 bp_upd_cnt_ws2, mispred_cnt_ws2,
                 (bp_upd_cnt_ws2 > 0) ? ((bp_upd_cnt_ws2 - mispred_cnt_ws2) * 100 / bp_upd_cnt_ws2) : 0,
                 stall_cnt_ws2);

        if (err_cnt == 0 && done_ws0 && done_ws2) begin
            $display(">>> Step 5 tb_soc 雙組態整合驗證全部 PASS! <<<");
        end else begin
            $display(">>> Step 5 tb_soc 失敗，錯誤數 = %0d, done_ws0=%b, done_ws2=%b <<<", err_cnt, done_ws0, done_ws2);
        end
        $finish;
    end

endmodule
