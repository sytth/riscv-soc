module branch_predictor #(
    parameter ENTRIES   = 64,
    parameter INDEX_W   = 6
) (
    input  wire        clk,
    input  wire        rst_n,

    input  wire [31:0] if_pc,
    output wire        pred_taken,
    output wire [31:0] pred_target,

    input  wire        ex_update_en,
    input  wire [31:0] ex_pc,
    input  wire        ex_actual_taken,
    input  wire [31:0] ex_actual_target
);

    localparam TAG_W = 32 - INDEX_W - 2;

    reg                btb_valid  [0:ENTRIES-1];
    reg  [TAG_W-1:0]   btb_tag    [0:ENTRIES-1];
    reg  [31:0]        btb_target [0:ENTRIES-1];
    reg  [1:0]         pht_state  [0:ENTRIES-1];

    wire [INDEX_W-1:0] if_idx;
    wire [TAG_W-1:0]   if_tag;
    wire               btb_hit;

    wire [INDEX_W-1:0] ex_idx;
    wire [TAG_W-1:0]   ex_tag;
    wire               ex_tag_match;

    integer i;

    assign if_idx = if_pc[INDEX_W+1:2];
    assign if_tag = if_pc[31:INDEX_W+2];

    assign btb_hit     = btb_valid[if_idx] && (btb_tag[if_idx] == if_tag);
    assign pred_taken  = btb_hit && pht_state[if_idx][1];
    assign pred_target = btb_hit ? btb_target[if_idx] : 32'd0;

    assign ex_idx       = ex_pc[INDEX_W+1:2];
    assign ex_tag       = ex_pc[31:INDEX_W+2];
    assign ex_tag_match = btb_valid[ex_idx] && (btb_tag[ex_idx] == ex_tag);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            for (i = 0; i < ENTRIES; i = i + 1) begin
                btb_valid[i]  <= 1'b0;
                btb_tag[i]    <= {TAG_W{1'b0}};
                btb_target[i] <= 32'd0;
                pht_state[i]  <= 2'b01;
            end
        end else if (ex_update_en) begin
            if (ex_actual_taken) begin
                btb_valid[ex_idx]  <= 1'b1;
                btb_tag[ex_idx]    <= ex_tag;
                btb_target[ex_idx] <= ex_actual_target;
                if (!ex_tag_match) begin
                    pht_state[ex_idx] <= 2'b10;
                end else if (pht_state[ex_idx] != 2'b11) begin
                    pht_state[ex_idx] <= pht_state[ex_idx] + 2'b01;
                end
            end else begin
                if (ex_tag_match && (pht_state[ex_idx] != 2'b00)) begin
                    pht_state[ex_idx] <= pht_state[ex_idx] - 2'b01;
                end else if (!ex_tag_match) begin
                    btb_valid[ex_idx]  <= 1'b1;
                    btb_tag[ex_idx]    <= ex_tag;
                    btb_target[ex_idx] <= ex_actual_target;
                    pht_state[ex_idx]  <= 2'b01;
                end
            end
        end
    end

endmodule
