`timescale 1ns/1ps

module tb_apb;

    reg         clk;
    reg         rst_n;

    reg         apb_req;
    reg         apb_write;
    reg  [31:0] apb_addr;
    reg  [31:0] apb_wdata;
    reg  [3:0]  apb_wstrb;
    wire [31:0] apb_rdata;
    wire        apb_done;
    wire        apb_slverr;

    wire [31:0] paddr;
    wire        psel_req;
    wire        penable;
    wire        pwrite;
    wire [31:0] pwdata;
    wire [3:0]  pstrb;
    wire [31:0] prdata;
    wire        pready;
    wire        pslverr;

    wire        psel0;
    wire [31:0] prdata0;
    wire        pready0;
    wire        pslverr0;

    wire        psel1;
    wire [31:0] prdata1;
    wire        pready1;
    wire        pslverr1;

    reg  [31:0] gpio_in;
    wire [31:0] gpio_out;
    wire [31:0] gpio_oe;
    wire        timer_irq;

    integer err_cnt;
    integer wait_seen_cnt;

    apb_bridge u_apb_bridge (
        .pclk       (clk),
        .presetn    (rst_n),
        .apb_req    (apb_req),
        .apb_write  (apb_write),
        .apb_addr   (apb_addr),
        .apb_wdata  (apb_wdata),
        .apb_wstrb  (apb_wstrb),
        .apb_rdata  (apb_rdata),
        .apb_done   (apb_done),
        .apb_slverr (apb_slverr),
        .paddr      (paddr),
        .psel_req   (psel_req),
        .penable    (penable),
        .pwrite     (pwrite),
        .pwdata     (pwdata),
        .pstrb      (pstrb),
        .prdata     (prdata),
        .pready     (pready),
        .pslverr    (pslverr)
    );

    apb_interconnect u_apb_interconnect (
        .psel_req (psel_req),
        .paddr    (paddr),
        .prdata   (prdata),
        .pready   (pready),
        .pslverr  (pslverr),
        .psel0    (psel0),
        .prdata0  (prdata0),
        .pready0  (pready0),
        .pslverr0 (pslverr0),
        .psel1    (psel1),
        .prdata1  (prdata1),
        .pready1  (pready1),
        .pslverr1 (pslverr1)
    );

    apb_gpio_wrapper #(
        .WAIT_STATES (2)
    ) u_apb_gpio (
        .pclk     (clk),
        .presetn  (rst_n),
        .psel     (psel0),
        .penable  (penable),
        .pwrite   (pwrite),
        .paddr    (paddr),
        .pwdata   (pwdata),
        .pstrb    (pstrb),
        .prdata   (prdata0),
        .pready   (pready0),
        .pslverr  (pslverr0),
        .gpio_in  (gpio_in),
        .gpio_out (gpio_out),
        .gpio_oe  (gpio_oe)
    );

    apb_timer_wrapper #(
        .WAIT_STATES (0)
    ) u_apb_timer (
        .pclk      (clk),
        .presetn   (rst_n),
        .psel      (psel1),
        .penable   (penable),
        .pwrite    (pwrite),
        .paddr     (paddr),
        .pwdata    (pwdata),
        .pstrb     (pstrb),
        .prdata    (prdata1),
        .pready    (pready1),
        .pslverr   (pslverr1),
        .timer_irq (timer_irq)
    );

    initial clk = 1'b0;
    always #5 clk = ~clk;

    task apb_do_write;
        input [31:0] addr;
        input [31:0] data;
        input        exp_err;
        output integer waits;
        integer timeout;
        begin
            waits   = 0;
            timeout = 0;
            @(negedge clk);
            apb_req   = 1'b1;
            apb_write = 1'b1;
            apb_addr  = addr;
            apb_wdata = data;
            apb_wstrb = 4'b1111;

            while (!apb_done && timeout < 20) begin
                @(posedge clk);
                #1;
                if (psel_req && penable && !pready) begin
                    waits = waits + 1;
                end
                timeout = timeout + 1;
            end

            if (timeout >= 20) begin
                $display("[FAIL] APB WRITE timeout addr=0x%08h", addr);
                err_cnt = err_cnt + 1;
            end else if (apb_slverr !== exp_err) begin
                $display("[FAIL] APB WRITE slverr addr=0x%08h got=%b exp=%b", addr, apb_slverr, exp_err);
                err_cnt = err_cnt + 1;
            end

            @(posedge clk);
            #1;
            apb_req   = 1'b0;
            apb_write = 1'b0;
        end
    endtask

    task apb_do_read;
        input [31:0] addr;
        input [31:0] exp_data;
        input        exp_err;
        output integer waits;
        integer timeout;
        begin
            waits   = 0;
            timeout = 0;
            @(negedge clk);
            apb_req   = 1'b1;
            apb_write = 1'b0;
            apb_addr  = addr;
            apb_wdata = 32'd0;
            apb_wstrb = 4'b0000;

            while (!apb_done && timeout < 20) begin
                @(posedge clk);
                #1;
                if (psel_req && penable && !pready) begin
                    waits = waits + 1;
                end
                timeout = timeout + 1;
            end

            if (timeout >= 20) begin
                $display("[FAIL] APB READ timeout addr=0x%08h", addr);
                err_cnt = err_cnt + 1;
            end else if (apb_slverr !== exp_err) begin
                $display("[FAIL] APB READ slverr addr=0x%08h got=%b exp=%b", addr, apb_slverr, exp_err);
                err_cnt = err_cnt + 1;
            end else if (!exp_err && apb_rdata !== exp_data) begin
                $display("[FAIL] APB READ addr=0x%08h got=0x%08h exp=0x%08h", addr, apb_rdata, exp_data);
                err_cnt = err_cnt + 1;
            end

            @(posedge clk);
            #1;
            apb_req = 1'b0;
        end
    endtask

    initial begin
        err_cnt   = 0;
        rst_n     = 1'b0;
        apb_req   = 1'b0;
        apb_write = 1'b0;
        apb_addr  = 32'd0;
        apb_wdata = 32'd0;
        apb_wstrb = 4'd0;
        gpio_in   = 32'hCAFE_BABE;

        repeat (3) @(posedge clk);
        rst_n = 1'b1;

        apb_do_write(32'h4000_0008, 32'h0000_00FF, 1'b0, wait_seen_cnt);
        if (wait_seen_cnt !== 2) begin
            $display("[FAIL] GPIO write wait_states got=%0d exp=2", wait_seen_cnt);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] GPIO APB WRITE wait_states = 2");
        end

        apb_do_write(32'h4000_0000, 32'h0000_00A5, 1'b0, wait_seen_cnt);
        if (gpio_out !== 32'h0000_00A5) begin
            $display("[FAIL] gpio_out got=0x%08h exp=0x000000a5", gpio_out);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] GPIO APB WRITE data_out = 0x000000a5");
        end

        apb_do_read(32'h4000_0004, 32'hCAFE_BABE, 1'b0, wait_seen_cnt);
        if (wait_seen_cnt !== 2) begin
            $display("[FAIL] GPIO read wait_states got=%0d exp=2", wait_seen_cnt);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] GPIO APB READ data_in = 0xcafebabe (wait_states=2)");
        end

        apb_do_write(32'h4000_1004, 32'h0000_0034, 1'b0, wait_seen_cnt);
        if (wait_seen_cnt !== 0) begin
            $display("[FAIL] TIMER write wait_states got=%0d exp=0", wait_seen_cnt);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] TIMER APB WRITE wait_states = 0");
        end

        apb_do_read(32'h4000_1004, 32'h0000_0034, 1'b0, wait_seen_cnt);
        $display("[PASS] TIMER APB READ CMP = 0x00000034");

        apb_do_read(32'h4000_F000, 32'd0, 1'b1, wait_seen_cnt);
        $display("[PASS] UNMAPPED APB READ 返回 PSLVERR=1 且無死鎖");

        if (err_cnt == 0) begin
            $display(">>> Step 3 tb_apb 全部 PASS! <<<");
        end else begin
            $display(">>> Step 3 tb_apb 失敗，錯誤數 = %0d <<<", err_cnt);
        end
        $finish;
    end

endmodule
