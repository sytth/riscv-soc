module mem_stage (

    input  wire [31:0] mem_alu_result,
    input  wire [31:0] mem_store_data,
    input  wire [2:0]  mem_funct3,
    input  wire        mem_mem_read,
    input  wire        mem_mem_write,

    output wire        dmem_wen,
    output wire        dmem_ren,
    output wire [31:0] dmem_addr,
    output wire [31:0] dmem_wdata,
    output wire [3:0]  dmem_wstrb,
    input  wire [31:0] dmem_rdata,

    output wire        apb_req,
    output wire        apb_write,
    output wire [31:0] apb_addr,
    output wire [31:0] apb_wdata,
    output wire [3:0]  apb_wstrb,
    input  wire [31:0] apb_rdata,
    input  wire        apb_done,

    output wire        apb_stall,
    output reg  [31:0] mem_load_data
);

    wire        mem_valid;
    wire        is_dmem;
    wire        is_apb;
    wire [1:0]  byte_offset;
    reg  [3:0]  wstrb;
    reg  [31:0] aligned_wdata;
    wire [31:0] raw_rdata;
    reg  [31:0] shifted_rdata;

    assign mem_valid   = mem_mem_read || mem_mem_write;
    assign is_dmem     = mem_valid && (mem_alu_result[31:16] == 16'h0001);
    assign is_apb      = mem_valid && (mem_alu_result[31:28] == 4'h4);
    assign byte_offset = mem_alu_result[1:0];

    always @(*) begin
        case (mem_funct3[1:0])
            2'b00: begin
                wstrb         = 4'b0001 << byte_offset;
                aligned_wdata = {4{mem_store_data[7:0]}};
            end
            2'b01: begin
                wstrb         = byte_offset[1] ? 4'b1100 : 4'b0011;
                aligned_wdata = {2{mem_store_data[15:0]}};
            end
            default: begin
                wstrb         = 4'b1111;
                aligned_wdata = mem_store_data;
            end
        endcase
    end

    assign dmem_wen   = is_dmem && mem_mem_write;
    assign dmem_ren   = is_dmem && mem_mem_read;
    assign dmem_addr  = mem_alu_result;
    assign dmem_wdata = aligned_wdata;
    assign dmem_wstrb = wstrb;

    assign apb_req   = is_apb && (!apb_done);
    assign apb_write = mem_mem_write;
    assign apb_addr  = mem_alu_result;
    assign apb_wdata = aligned_wdata;
    assign apb_wstrb = wstrb;
    assign apb_stall = is_apb && (!apb_done);

    assign raw_rdata = is_apb ? apb_rdata : dmem_rdata;

    always @(*) begin
        shifted_rdata = raw_rdata >> (byte_offset * 8);
        case (mem_funct3)
            3'b000:  mem_load_data = {{24{shifted_rdata[7]}},  shifted_rdata[7:0]};
            3'b001:  mem_load_data = {{16{shifted_rdata[15]}}, shifted_rdata[15:0]};
            3'b010:  mem_load_data = raw_rdata;
            3'b100:  mem_load_data = {24'd0, shifted_rdata[7:0]};
            3'b101:  mem_load_data = {16'd0, shifted_rdata[15:0]};
            default: mem_load_data = raw_rdata;
        endcase
    end

endmodule
