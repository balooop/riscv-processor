
module l2_cache_way(  
    input clk,
    input rst,
    // rindex and windex
    input logic     [2:0] set_addr,

    // tag array
    input logic     [23:0] tag_addr,
    input logic     tag_ld,
    output logic    [23:0] tag_out,
    
    // data array
    input logic     data_wen_sel,   
    input logic     [255:0] data_in, 
    output logic    [255:0] data_out,
    
    // dirty array
    input logic dirty_ld,
    input logic dirty_in,
    output logic dirty_out,

    // valid array
    input logic valid_ld,
    input logic valid_in,
    output logic valid_out
);

logic [31:0] data_write_mask;

data_array data(
    .clk(clk),
    .write_en(data_write_mask),
    .rindex(set_addr),
    .windex(set_addr),
    .datain(data_in),
    .dataout(data_out)
);

array #(.width(24)) tag(
    .clk(clk),
    .load(tag_ld),
    .rindex(set_addr),
    .windex(set_addr),
    .datain(tag_addr),
    .dataout(tag_out)
);

array #(.width(1)) valid(
    .clk(clk),
    .load(valid_ld),
    .rindex(set_addr),
    .windex(set_addr),
    .datain(valid_in),
    .dataout(valid_out)
);

array #(.width(1)) dirty(
    .clk(clk),
    .load(dirty_ld),
    .rindex(set_addr),
    .windex(set_addr),
    .datain(dirty_in),
    .dataout(dirty_out)
);

always_comb begin : wen_mux
    if(data_wen_sel == 1'b0)        data_write_mask = 32'h0;
    else                            data_write_mask = 32'hFFFFFFFF;
end

endmodule : l2_cache_way