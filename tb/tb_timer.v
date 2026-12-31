`timescale 1ns/1ps

module tb_timer;

    reg         clk;
    reg         rst_n;
    reg         reg_wen;
    reg         reg_ren;
    reg  [7:0]  reg_addr;
    reg  [31:0] reg_wdata;
    wire [31:0] reg_rdata;
    wire        timer_irq;

    integer err_cnt;
    integer irq_cnt;

    timer_ctrl dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .reg_wen   (reg_wen),
        .reg_ren   (reg_ren),
        .reg_addr  (reg_addr),
        .reg_wdata (reg_wdata),
        .reg_rdata (reg_rdata),
        .timer_irq (timer_irq)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task reg_write;
        input [7:0]  addr;
        input [31:0] data;
        begin
            @(negedge clk);
            reg_wen   = 1'b1;
            reg_addr  = addr;
            reg_wdata = data;
            @(posedge clk);
            #1;
            reg_wen   = 1'b0;
        end
    endtask

    task check_read;
        input [7:0]   addr;
        input [31:0]  expected;
        input [127:0] name;
        begin
            @(negedge clk);
            reg_ren  = 1'b1;
            reg_addr = addr;
            #1;
            if (reg_rdata !== expected) begin
                $display("[FAIL] %0s: got 0x%08h, exp 0x%08h", name, reg_rdata, expected);
                err_cnt = err_cnt + 1;
            end else begin
                $display("[PASS] %0s = 0x%08h", name, reg_rdata);
            end
            reg_ren = 1'b0;
        end
    endtask

    initial begin
        err_cnt   = 0;
        irq_cnt   = 0;
        rst_n     = 1'b0;
        reg_wen   = 1'b0;
        reg_ren   = 1'b0;
        reg_addr  = 8'd0;
        reg_wdata = 32'd0;

        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        reg_write(8'h04, 32'd5);
        reg_write(8'h08, 32'd0);
        reg_write(8'h0C, 32'd0);
        reg_write(8'h00, 32'b101);

        repeat (6) @(posedge clk);
        #1;
        if (timer_irq !== 1'b1) begin
            $display("[FAIL] ONE_SHOT_IRQ 未拉高");
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] ONE_SHOT_IRQ 已拉高");
        end
        check_read(8'h10, 32'd1, "ONE_SHOT_STATUS");
        check_read(8'h00, 32'b100, "ONE_SHOT_AUTO_STOP");

        reg_write(8'h10, 32'd1);
        #1;
        if (timer_irq !== 1'b0) begin
            $display("[FAIL] W1C 後 timer_irq 未清除");
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] W1C 已清除 timer_irq");
        end
        check_read(8'h10, 32'd0, "STATUS_CLEARED");

        reg_write(8'h04, 32'd2);
        reg_write(8'h08, 32'd0);
        reg_write(8'h0C, 32'd1);
        reg_write(8'h00, 32'b111);

        repeat (5) @(posedge clk);
        check_read(8'h10, 32'd0, "PRESCALE_NOT_YET");
        repeat (2) @(posedge clk);
        check_read(8'h10, 32'd1, "PRESCALE_TRIGGER");

        reg_write(8'h10, 32'd1);
        repeat (6) @(posedge clk);
        check_read(8'h10, 32'd1, "AUTO_RELOAD_AGAIN");

        if (err_cnt == 0) begin
            $display(">>> Step 2 tb_timer 全部 PASS! <<<");
        end else begin
            $display(">>> Step 2 tb_timer 失敗，錯誤數 = %0d <<<", err_cnt);
        end
        $finish;
    end

endmodule
