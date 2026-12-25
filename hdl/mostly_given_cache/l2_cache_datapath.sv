import rv32i_types::*;

module l2_cache_datapath(
    input logic clk,
    input logic rst,
    
    output logic        [255:0] cache_out,

    // ARBITER <-> L2 CACHE
    input   rv32i_word  mem_address,
    input   logic       [255:0] mem_wdata,      // from arbiter
    input   logic       [31:0] mem_byte_enable, // from arbiter

    // L2 CACHE <-> Cacheline Adapter
    input logic			[7:0] pmem_addr_sel,
    output  rv32i_word  pmem_address,
    input   logic       [255:0] pmem_rdata,

    // CACHE HIT
    output logic        cache_hit,
    output logic        [7:0]  one_hot_hit,         


    input logic         datain_sel,
    input logic         data0_wen_sel, data1_wen_sel, data2_wen_sel, data3_wen_sel, data4_wen_sel, data5_wen_sel, data6_wen_sel, data7_wen_sel, 
    input logic         [2:0] way_to_go,  // i'm so funny

    // tag0-7 <-> CONTROL
    input logic         tag0_ld, tag1_ld, tag2_ld, tag3_ld, tag4_ld, tag5_ld, tag6_ld, tag7_ld,
    output logic        [23:0] tag0_out, tag1_out, tag2_out, tag3_out, tag4_out, tag5_out, tag6_out, tag7_out, 

    // valid0-7 <-> CONTROL
    input logic         valid0_ld, valid1_ld, valid2_ld, valid3_ld, valid4_ld, valid5_ld, valid6_ld, valid7_ld, 
    input logic         valid0_in, valid1_in, valid2_in, valid3_in, valid4_in, valid5_in, valid6_in, valid7_in, 
    output logic        valid0_out, valid1_out, valid2_out, valid3_out, valid4_out, valid5_out, valid6_out, valid7_out,
    

    // dirty0-7 <-> CONTROL
    input logic         dirty1_ld, dirty0_ld, dirty2_ld, dirty3_ld, dirty4_ld, dirty5_ld, dirty6_ld, dirty7_ld, 
    input logic         dirty1_in, dirty0_in, dirty2_in, dirty3_in, dirty4_in, dirty5_in, dirty6_in, dirty7_in,
    output logic        dirty1_out, dirty0_out, dirty2_out, dirty3_out, dirty4_out, dirty5_out, dirty6_out, dirty7_out,

    // LRU <-> CONTROL
    input logic         lru_ld,
    input logic         [6:0] lru_in,
    output logic        [6:0] lru_way,
    output logic        [2:0] lru_out

    // MUX
);

// local signals
logic [23:0]    tag_addr;
logic [2:0]     set_addr;
logic [4:0]     offset_addr;
logic [255:0]   data_in;
logic [255:0]   data0_out, data1_out, data2_out, data3_out, data4_out, data5_out, data6_out, data7_out;
// break down mem_address into three components
assign tag_addr = mem_address[31:8];
assign set_addr = mem_address[7:5];
assign offset_addr = mem_address[4:0];


always_comb begin : hit_decider
    // set one-hot hit vector to determine which way we have a hit in
    if(valid0_out && (tag0_out == tag_addr)) begin
        one_hot_hit = 8'h01;
        cache_hit = 1'b1;
    end             
    else if(valid1_out && (tag1_out == tag_addr)) begin
        one_hot_hit = 8'h02;
        cache_hit = 1'b1;
    end         
    else if(valid2_out && (tag2_out == tag_addr)) begin
        one_hot_hit = 8'h04;
        cache_hit = 1'b1;
    end         
    else if(valid3_out && (tag3_out == tag_addr)) begin
        one_hot_hit = 8'h08;
        cache_hit = 1'b1;
    end         
    else if(valid4_out && (tag4_out == tag_addr)) begin
        one_hot_hit = 8'h10;
        cache_hit = 1'b1;
    end         
    else if(valid5_out && (tag5_out == tag_addr)) begin
        one_hot_hit = 8'h20;
        cache_hit = 1'b1;
    end         
    else if(valid6_out && (tag6_out == tag_addr)) begin
        one_hot_hit = 8'h40;
        cache_hit = 1'b1;
    end         
    else if(valid7_out && (tag7_out == tag_addr)) begin
        one_hot_hit = 8'h80;
        cache_hit = 1'b1;
    end         
    else begin
        one_hot_hit = 8'h00;
        cache_hit = 1'b0;
    end         
end

l2_cache_way way0(
    .*, 
    .set_addr(set_addr),

    .tag_addr(tag_addr),
    .tag_ld(tag0_ld),
    .tag_out(tag0_out),

    .data_wen_sel(data0_wen_sel),
    .data_in(data_in),
    .data_out(data0_out),

    .dirty_ld(dirty0_ld),
    .dirty_in(dirty0_in),
    .dirty_out(dirty0_out),

    .valid_ld(valid0_ld),
    .valid_in(valid0_in),
    .valid_out(valid0_out)
);

l2_cache_way way1(
    .*, 
    .set_addr(set_addr),

    .tag_addr(tag_addr),
    .tag_ld(tag1_ld),
    .tag_out(tag1_out),

    .data_wen_sel(data1_wen_sel),
    .data_in(data_in),
    .data_out(data1_out),

    .dirty_ld(dirty1_ld),
    .dirty_in(dirty1_in),
    .dirty_out(dirty1_out),

    .valid_ld(valid1_ld),
    .valid_in(valid1_in),
    .valid_out(valid1_out)
);

l2_cache_way way2(
    .*, 
    .set_addr(set_addr),

    .tag_addr(tag_addr),
    .tag_ld(tag2_ld),
    .tag_out(tag2_out),

    .data_wen_sel(data2_wen_sel),
    .data_in(data_in),
    .data_out(data2_out),

    .dirty_ld(dirty2_ld),
    .dirty_in(dirty2_in),
    .dirty_out(dirty2_out),

    .valid_ld(valid2_ld),
    .valid_in(valid2_in),
    .valid_out(valid2_out)
);

l2_cache_way way3(
    .*, 
    .set_addr(set_addr),

    .tag_addr(tag_addr),
    .tag_ld(tag3_ld),
    .tag_out(tag3_out),

    .data_wen_sel(data3_wen_sel),
    .data_in(data_in),
    .data_out(data3_out),

    .dirty_ld(dirty3_ld),
    .dirty_in(dirty3_in),
    .dirty_out(dirty3_out),

    .valid_ld(valid3_ld),
    .valid_in(valid3_in),
    .valid_out(valid3_out)
);

l2_cache_way way4(
    .*, 
    .set_addr(set_addr),

    .tag_addr(tag_addr),
    .tag_ld(tag4_ld),
    .tag_out(tag4_out),

    .data_wen_sel(data4_wen_sel),
    .data_in(data_in),
    .data_out(data4_out),

    .dirty_ld(dirty4_ld),
    .dirty_in(dirty4_in),
    .dirty_out(dirty4_out),

    .valid_ld(valid4_ld),
    .valid_in(valid4_in),
    .valid_out(valid4_out)
);

l2_cache_way way5(
    .*, 
    .set_addr(set_addr),

    .tag_addr(tag_addr),
    .tag_ld(tag5_ld),
    .tag_out(tag5_out),

    .data_wen_sel(data5_wen_sel),
    .data_in(data_in),
    .data_out(data5_out),

    .dirty_ld(dirty5_ld),
    .dirty_in(dirty5_in),
    .dirty_out(dirty5_out),

    .valid_ld(valid5_ld),
    .valid_in(valid5_in),
    .valid_out(valid5_out)
);

l2_cache_way way6(
    .*, 
    .set_addr(set_addr),

    .tag_addr(tag_addr),
    .tag_ld(tag6_ld),
    .tag_out(tag6_out),

    .data_wen_sel(data6_wen_sel),
    .data_in(data_in),
    .data_out(data6_out),

    .dirty_ld(dirty6_ld),
    .dirty_in(dirty6_in),
    .dirty_out(dirty6_out),

    .valid_ld(valid6_ld),
    .valid_in(valid6_in),
    .valid_out(valid6_out)
);

l2_cache_way way7(
    .*, 
    .set_addr(set_addr),

    .tag_addr(tag_addr),
    .tag_ld(tag7_ld),
    .tag_out(tag7_out),

    .data_wen_sel(data7_wen_sel),
    .data_in(data_in),
    .data_out(data7_out),

    .dirty_ld(dirty7_ld),
    .dirty_in(dirty7_in),
    .dirty_out(dirty7_out),

    .valid_ld(valid7_ld),
    .valid_in(valid7_in),
    .valid_out(valid7_out)
);

l2_cache_pseudo_lru pseudo_lru(
    .*,
    .lru_in(lru_in),
    .lru_ld(lru_ld),
    .lru_way(lru_way),
    .lru_out(lru_out)
);

always_comb begin : muxes
    unique case (datain_sel)
        1'b0:       data_in = pmem_rdata;   // data comes from the cacheline adapter
        1'b1:       data_in = mem_wdata;    // data comes from the arbiter
        default:    data_in = pmem_rdata;
    endcase
    
    unique case (pmem_addr_sel)
        8'h00:      pmem_address = {mem_address[31:5], 5'b0000};
        8'h01:      pmem_address = {tag0_out, set_addr, 5'b00000}; 
        8'h02:      pmem_address = {tag1_out, set_addr, 5'b00000}; 
        8'h04:      pmem_address = {tag2_out, set_addr, 5'b00000}; 
        8'h08:      pmem_address = {tag3_out, set_addr, 5'b00000}; 
        8'h10:      pmem_address = {tag4_out, set_addr, 5'b00000}; 
        8'h20:      pmem_address = {tag5_out, set_addr, 5'b00000}; 
        8'h40:      pmem_address = {tag6_out, set_addr, 5'b00000}; 
        8'h80:      pmem_address = {tag7_out, set_addr, 5'b00000}; 
        default:    pmem_address = {mem_address[31:5], 5'b00000};
    endcase
    
    unique case(way_to_go)
        3'b000:     cache_out = data0_out;
        3'b001:     cache_out = data1_out;
        3'b010:     cache_out = data2_out;
        3'b011:     cache_out = data3_out;
        3'b100:     cache_out = data4_out;
        3'b101:     cache_out = data5_out;
        3'b110:     cache_out = data6_out;
        3'b111:     cache_out = data7_out;
        default:    cache_out = data0_out;        
    endcase
end

endmodule : l2_cache_datapath