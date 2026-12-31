module soc_top #(
    parameter IMEM_HEX          = "",
    parameter GPIO_WAIT_STATES  = 0,
    parameter TIMER_WAIT_STATES = 0,
    parameter BP_ENTRIES        = 64,
    parameter BP_INDEX_W        = 6
) (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] gpio_in,
    output wire [31:0] gpio_out,
    output wire [31:0] gpio_oe,
    output wire        timer_irq,

    output wire        dbg_ex_mispredict,
    output wire        dbg_apb_stall,
    output wire        dbg_bp_ex_update_en,
    output wire        dbg_apb_slverr
);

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
    wire [31:0] apb_rdata;
    wire        apb_done;

    wire [31:0] bp_if_pc;
    wire        bp_pred_taken;
    wire [31:0] bp_pred_target;
    wire        bp_ex_update_en;
    wire [31:0] bp_ex_pc;
    wire        bp_ex_actual_taken;
    wire [31:0] bp_ex_actual_target;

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

    assign dbg_bp_ex_update_en = bp_ex_update_en;

    riscv_core u_riscv_core (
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
        .bp_pred_taken       (bp_pred_taken),
        .bp_pred_target      (bp_pred_target),
        .bp_ex_update_en     (bp_ex_update_en),
        .bp_ex_pc            (bp_ex_pc),
        .bp_ex_actual_taken  (bp_ex_actual_taken),
        .bp_ex_actual_target (bp_ex_actual_target),
        .dbg_ex_mispredict   (dbg_ex_mispredict),
        .dbg_apb_stall       (dbg_apb_stall)
    );

    branch_predictor #(
        .ENTRIES (BP_ENTRIES),
        .INDEX_W (BP_INDEX_W)
    ) u_branch_predictor (
        .clk              (clk),
        .rst_n            (rst_n),
        .if_pc            (bp_if_pc),
        .pred_taken       (bp_pred_taken),
        .pred_target      (bp_pred_target),
        .ex_update_en     (bp_ex_update_en),
        .ex_pc            (bp_ex_pc),
        .ex_actual_taken  (bp_ex_actual_taken),
        .ex_actual_target (bp_ex_actual_target)
    );

    imem_rom #(
        .INIT_HEX (IMEM_HEX)
    ) u_imem_rom (
        .addr  (imem_addr),
        .rdata (imem_rdata)
    );

    dmem_ram u_dmem_ram (
        .clk   (clk),
        .wen   (dmem_wen),
        .ren   (dmem_ren),
        .addr  (dmem_addr),
        .wdata (dmem_wdata),
        .wstrb (dmem_wstrb),
        .rdata (dmem_rdata)
    );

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
        .apb_slverr (dbg_apb_slverr),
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
        .WAIT_STATES (GPIO_WAIT_STATES)
    ) u_apb_gpio_wrapper (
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
        .WAIT_STATES (TIMER_WAIT_STATES)
    ) u_apb_timer_wrapper (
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

endmodule
