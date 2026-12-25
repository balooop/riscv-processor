module l2_cache (
  input clk,
  input rst,

  /* CPU memory signals */
  input logic   mem_read,
  input logic   mem_write,
  input logic   [3:0] mem_byte_enable_arb,
  input logic   [31:0] mem_address,
  input logic   [255:0] mem_wdata,
  output logic  [255:0] mem_rdata,
  output logic  mem_resp,

  /* Physical memory signals */
  input logic   pmem_resp,
  input logic   [255:0] pmem_rdata,
  output logic  [31:0] pmem_address,
  output logic  [255:0] pmem_wdata,
  output logic  pmem_read,
  output logic  pmem_write,

  // performance counter
  output int  l2_total_access_counter,
  output int  l2_hit_counter,
  output int  l2_miss_counter,
  output int  l2_way0_counter, l2_way1_counter, l2_way2_counter, l2_way3_counter, l2_way4_counter, l2_way5_counter, l2_way6_counter, l2_way7_counter
);

// internal signals
logic         cache_hit;
logic         [7:0] one_hot_hit;

logic         lru_ld;
logic         [6:0] lru_in;
logic         [6:0] lru_way;
logic         [2:0] lru_out;

logic         dirty1_ld, dirty0_ld, dirty2_ld, dirty3_ld, dirty4_ld, dirty5_ld, dirty6_ld, dirty7_ld;
logic         dirty1_in, dirty0_in, dirty2_in, dirty3_in, dirty4_in, dirty5_in, dirty6_in, dirty7_in;
logic         dirty1_out, dirty0_out, dirty2_out, dirty3_out, dirty4_out, dirty5_out, dirty6_out, dirty7_out;

logic         valid0_ld, valid1_ld, valid2_ld, valid3_ld, valid4_ld, valid5_ld, valid6_ld, valid7_ld;
logic         valid0_in, valid1_in, valid2_in, valid3_in, valid4_in, valid5_in, valid6_in, valid7_in;
logic         valid0_out, valid1_out, valid2_out, valid3_out, valid4_out, valid5_out, valid6_out, valid7_out;


logic         tag0_ld, tag1_ld, tag2_ld, tag3_ld, tag4_ld, tag5_ld, tag6_ld, tag7_ld;
logic         [23:0] tag0_out, tag1_out, tag2_out, tag3_out, tag4_out, tag5_out, tag6_out, tag7_out;

logic         datain_sel;
logic         data0_wen_sel, data1_wen_sel, data2_wen_sel, data3_wen_sel, data4_wen_sel, data5_wen_sel, data6_wen_sel, data7_wen_sel;
logic         [2:0] way_to_go;  // i'm so funny
logic         [7:0] pmem_addr_sel;

logic         [255:0] cache_out;

assign pmem_wdata = cache_out;
assign mem_rdata = cache_out;

logic [31:0] mem_byte_enable;
assign mem_byte_enable = {28'h0, mem_byte_enable_arb} << (mem_address[4:2]*4);


l2_cache_control control(.*);

l2_cache_datapath datapath(.*);

// hit performance counter
always_ff @(posedge clk) begin : berformance_bounter
  if(rst) begin
    l2_total_access_counter <= 0;
    l2_hit_counter <= 0;
    l2_miss_counter <= 0;
    l2_way0_counter <= 0;
    l2_way1_counter <= 0;
    l2_way2_counter <= 0;
    l2_way3_counter <= 0;
    l2_way4_counter <= 0;
    l2_way5_counter <= 0;
    l2_way6_counter <= 0;
    l2_way7_counter <= 0;
  end
  else if(mem_read || mem_write) begin
    l2_total_access_counter <= l2_total_access_counter +  1;  
    if(cache_hit)           l2_hit_counter <= l2_hit_counter + 1;
    else                    l2_miss_counter <= l2_miss_counter + 1;
    case (way_to_go) 
      3'd0:                 l2_way0_counter <= l2_way0_counter + 1;
      3'd1:                 l2_way1_counter <= l2_way1_counter + 1;
      3'd2:                 l2_way2_counter <= l2_way2_counter + 1;
      3'd3:                 l2_way3_counter <= l2_way3_counter + 1;
      3'd4:                 l2_way4_counter <= l2_way4_counter + 1;
      3'd5:                 l2_way5_counter <= l2_way5_counter + 1;
      3'd6:                 l2_way6_counter <= l2_way6_counter + 1;
      3'd7:                 l2_way7_counter <= l2_way7_counter + 1;

    endcase
  end    
end


endmodule : l2_cache