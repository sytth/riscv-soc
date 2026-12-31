`timescale 1ns/1ps

module tb_gpio;

    reg         clk;
    reg         rst_n;
    reg         reg_wen;
    reg         reg_ren;
    reg  [7:0]  reg_addr;
    reg  [31:0] reg_wdata;
    wire [31:0] reg_rdata;
    reg  [31:0] gpio_in;
    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;

    integer err_cnt;

    gpio_ctrl dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .reg_wen   (reg_wen),
        .reg_ren   (reg_ren),
        .reg_addr  (reg_addr),
        .reg_wdata (reg_wdata),
        .reg_rdata (reg_rdata),
        .gpio_in   (gpio_in),
        .gpio_out  (gpio_out),
        .gpio_oe   (gpio_oe)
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

    task check_val;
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
        err_cnt   = 0;
        rst_n     = 1'b0;
        reg_wen   = 1'b0;
        reg_ren   = 1'b0;
        reg_addr  = 8'd0;
        reg_wdata = 32'd0;
        gpio_in   = 32'd0;

        repeat (2) @(posedge clk);
        rst_n = 1'b1;

        reg_write(8'h08, 32'h0000_00FF);
        check_val(gpio_oe, 32'h0000_00FF, "GPIO_OE");
        check_read(8'h08, 32'h0000_00FF, "READ_DIR");

        reg_write(8'h00, 32'h0000_0055);
        check_val(gpio_out, 32'h0000_0055, "GPIO_OUT_INIT");

        reg_write(8'h0C, 32'h0000_00AA);
        check_val(gpio_out, 32'h0000_00FF, "GPIO_SET");

        reg_write(8'h10, 32'h0000_0055);
        check_val(gpio_out, 32'h0000_00AA, "GPIO_CLR");
        check_read(8'h00, 32'h0000_00AA, "READ_OUT");

        gpio_in = 32'h1234_5678;
        @(posedge clk);
        check_read(8'h04, 32'h0000_0000, "GPIO_IN_SYNC_FF1");
        @(posedge clk);
        check_read(8'h04, 32'h1234_5678, "GPIO_IN_SYNC_FF2");

        if (err_cnt == 0) begin
            $display(">>> Step 2 tb_gpio 全部 PASS! <<<");
        end else begin
            $display(">>> Step 2 tb_gpio 失敗，錯誤數 = %0d <<<", err_cnt);
        end
        $finish;
    end

endmodule
