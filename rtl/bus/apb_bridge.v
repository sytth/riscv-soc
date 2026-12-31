module apb_bridge (
    input  wire        pclk,
    input  wire        presetn,

    input  wire        apb_req,
    input  wire        apb_write,
    input  wire [31:0] apb_addr,
    input  wire [31:0] apb_wdata,
    input  wire [3:0]  apb_wstrb,
    output wire [31:0] apb_rdata,
    output wire        apb_done,
    output wire        apb_slverr,

    output reg  [31:0] paddr,
    output reg         psel_req,
    output reg         penable,
    output reg         pwrite,
    output reg  [31:0] pwdata,
    output reg  [3:0]  pstrb,
    input  wire [31:0] prdata,
    input  wire        pready,
    input  wire        pslverr
);

    localparam ST_IDLE   = 2'd0;
    localparam ST_SETUP  = 2'd1;
    localparam ST_ACCESS = 2'd2;

    reg [1:0]  state;
    reg [31:0] apb_rdata_reg;
    reg        apb_slverr_reg;

    assign apb_done   = (state == ST_ACCESS) && pready;
    assign apb_rdata  = apb_done ? prdata  : apb_rdata_reg;
    assign apb_slverr = apb_done ? pslverr : apb_slverr_reg;

    always @(posedge pclk or negedge presetn) begin
        if (!presetn) begin
            state          <= ST_IDLE;
            paddr          <= 32'd0;
            psel_req       <= 1'b0;
            penable        <= 1'b0;
            pwrite         <= 1'b0;
            pwdata         <= 32'd0;
            pstrb          <= 4'd0;
            apb_rdata_reg  <= 32'd0;
            apb_slverr_reg <= 1'b0;
        end else begin
            case (state)
                ST_IDLE: begin
                    penable <= 1'b0;
                    if (apb_req) begin
                        state    <= ST_SETUP;
                        psel_req <= 1'b1;
                        paddr    <= apb_addr;
                        pwrite   <= apb_write;
                        pwdata   <= apb_wdata;
                        pstrb    <= apb_write ? apb_wstrb : 4'd0;
                    end else begin
                        psel_req <= 1'b0;
                    end
                end

                ST_SETUP: begin
                    state    <= ST_ACCESS;
                    psel_req <= 1'b1;
                    penable  <= 1'b1;
                end

                ST_ACCESS: begin
                    if (pready) begin
                        state          <= ST_IDLE;
                        psel_req       <= 1'b0;
                        penable        <= 1'b0;
                        apb_rdata_reg  <= prdata;
                        apb_slverr_reg <= pslverr;
                    end
                end

                default: begin
                    state    <= ST_IDLE;
                    psel_req <= 1'b0;
                    penable  <= 1'b0;
                end
            endcase
        end
    end

endmodule
