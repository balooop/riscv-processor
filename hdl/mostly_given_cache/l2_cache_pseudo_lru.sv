module l2_cache_pseudo_lru(  
    input clk,
    input logic         [2:0] set_addr,
    input logic         [6:0] lru_in,
    input logic         lru_ld,
    output logic        [6:0] lru_way,
    output logic        [2:0] lru_out
);

array #(.width(7)) lru(
    .clk(clk),
    .load(lru_ld),
    .rindex(set_addr),
    .windex(set_addr),
    .datain(lru_in),
    .dataout(lru_way)
);

always_comb begin : beenis
    // 11x1xxx
    if(lru_way[6] && lru_way[5] && lru_way[3])          lru_out = 3'b000;
    // 11x0xxx
    else if(lru_way[6] && lru_way[5] && !lru_way[3])    lru_out = 3'b001;
    // 10xx1xx
    else if(lru_way[6] && !lru_way[5] && lru_way[2])    lru_out = 3'b010;
    // 10xx0xx
    else if(lru_way[6] && !lru_way[5] && !lru_way[2])   lru_out = 3'b011;
    // 0x1xx1x
    else if(!lru_way[6] && lru_way[4] && lru_way[1])    lru_out = 3'b100;
    // 0x1xx0x
    else if(!lru_way[6] && lru_way[4] && !lru_way[1])   lru_out = 3'b101;
    // 0x0xxx1
    else if(!lru_way[6] && !lru_way[4] && lru_way[0])   lru_out = 3'b110;
    // 0x0xxx0
    else if(!lru_way[6] && !lru_way[4] && !lru_way[0])  lru_out = 3'b111;
    // beeins
    else                                                lru_out = 3'b111;
end


endmodule : l2_cache_pseudo_lru