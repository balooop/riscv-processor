import rv32i_types::*;

module mem_subsystem(
    input logic clk,
    input logic rst,

    // icache
    input logic         icache_read,
    input rv32i_word    icache_addr,
    output rv32i_word   icache_rdata,
    output logic        icache_resp,

    // dcache
    input logic         dcache_read,
    input logic         dcache_write,
    input rv32i_word    dcache_addr,
    input logic         [3:0] dcache_byte_en,
    input rv32i_word    dcache_wdata,
    output rv32i_word   dcache_rdata,
    output logic        dcache_resp,

    output logic        pmem_read,
    output logic        pmem_write,
    output rv32i_word   pmem_addr,
    output logic        [63:0] pmem_wdata,
    input logic         [63:0] pmem_rdata,
    input logic         pmem_resp,

    // l2 performance counters
    output int          l2_total_access_counter,
    output int          l2_hit_counter,
    output int          l2_miss_counter,
    output int          l2_way0_counter, l2_way1_counter, l2_way2_counter, l2_way3_counter, l2_way4_counter, l2_way5_counter, l2_way6_counter, l2_way7_counter,

    // ewb performance counter
    output int          ewb_eviction_counter,
    output int          ewb_write_counter
);

// arbiter icache signals
logic       ipmem_read;
logic       ipmem_write;
rv32i_word  ipmem_addr;
logic       [255:0] ipmem_wdata;
logic       [255:0] ipmem_rdata;
logic       [3:0] ipmem_byte_en;
logic       ipmem_resp;

// arbiter dcache signals
logic       dpmem_read;
logic       dpmem_write;
rv32i_word  dpmem_addr;
logic       [255:0] dpmem_wdata;
logic       [255:0] dpmem_rdata;
logic       [3:0] dpmem_byte_en;
logic       dpmem_resp;

// l2 cache signals
logic       l2_read;
logic       l2_write;
rv32i_word  l2_addr;
logic       [255:0] l2_wdata;
logic       [255:0] l2_rdata;
logic       l2_resp;

// ewb signals
logic       ewb_read;
logic       ewb_write;
rv32i_word  ewb_addr;
logic       [255:0] ewb_wdata;
logic       [255:0] ewb_rdata;
logic       ewb_resp;

// cacheline adapter signals
logic       ca_read;
logic       ca_write;
rv32i_word  ca_addr;
logic       [255:0] ca_wdata;
logic       [255:0] ca_rdata;
logic       ca_resp;



cache icache(
    .*,
    // cpu --> icache
    .mem_read(icache_read),
    .mem_write(1'b0),
    .mem_byte_enable_cpu(4'b0),
    .mem_address(icache_addr),
    .mem_wdata_cpu(32'b0),

    .mem_resp(icache_resp),
    .mem_rdata_cpu(icache_rdata),
   
    // icache --> cacheline
    .pmem_read(ipmem_read),
    .pmem_write(ipmem_write),
    .pmem_address(ipmem_addr),
    .pmem_wdata(ipmem_wdata),
    .pmem_rdata(ipmem_rdata),
    .pmem_resp(ipmem_resp)
);

cache dcache(
    .*,
    // cpu --> dcache
    .mem_read(dcache_read),
    .mem_write(dcache_write),
    .mem_byte_enable_cpu(dcache_byte_en),
    .mem_address(dcache_addr),
    .mem_wdata_cpu(dcache_wdata),
    .mem_rdata_cpu(dcache_rdata),
    .mem_resp(dcache_resp),
    
    // dcache --> arbiter
    .pmem_read(ewb_read),
    .pmem_write(ewb_write),
    .pmem_address(ewb_addr),
    .pmem_wdata(ewb_wdata),
    .pmem_rdata(ewb_rdata),
    .pmem_resp(ewb_resp)
);

// ewb
eviction_write_buffer ewb(
    .*,
    // l2 --> ewb signals
    .mem_read(ewb_read),
    .mem_write(ewb_write),
    .mem_addr(ewb_addr),
    .mem_wdata(ewb_wdata),
    .mem_rdata(ewb_rdata),
    .mem_resp(ewb_resp),

    // ewb --> cacheline adapter
    .pmem_read(dpmem_read),
    .pmem_write(dpmem_write),
    .pmem_addr(dpmem_addr),             
    .pmem_wdata(dpmem_wdata),
    .pmem_rdata(dpmem_rdata),
    .pmem_resp(dpmem_resp),

    //
    .ewb_eviction_counter(ewb_eviction_counter),
    .ewb_write_counter(ewb_write_counter)
);

arbiter arbiter(
    .clk(clk),
    .rst(rst),
    // dcache --> arbiter
    .dpmem_read(dpmem_read),
    .dpmem_write(dpmem_write),
    .dpmem_addr(dpmem_addr),
    .dpmem_wdata(dpmem_wdata),
    .dpmem_rdata(dpmem_rdata),
    .dpmem_resp(dpmem_resp),
    
    // icache --> arbiter
    .ipmem_read(ipmem_read),
    .ipmem_write(ipmem_write),
    .ipmem_addr(ipmem_addr),
    .ipmem_wdata(ipmem_wdata),
    .ipmem_rdata(ipmem_rdata),
    .ipmem_resp(ipmem_resp),
    
    // arbiter --> l2
    .l2_read(l2_read),
    .l2_write(l2_write),
    .l2_addr(l2_addr),
    .l2_wdata(l2_wdata),
    .l2_rdata(l2_rdata),
    .l2_resp(l2_resp)
);

l2_cache l2_cache(
    .*,
    // arbiter --> l2
    .mem_read(l2_read),
    .mem_write(l2_write),
    .mem_byte_enable_arb(4'hF),
    .mem_address(l2_addr),
    .mem_wdata(l2_wdata),
    .mem_rdata(l2_rdata),
    .mem_resp(l2_resp),
    
    // l2 --> cacheline adapter
    .pmem_read(ca_read),
    .pmem_address(ca_addr),
    .pmem_write(ca_write),
    .pmem_wdata(ca_wdata),
    .pmem_rdata(ca_rdata),
    .pmem_resp(ca_resp),
    
    .l2_total_access_counter(l2_total_access_counter),
    .l2_hit_counter(l2_hit_counter),
    .l2_miss_counter(l2_miss_counter),
    .l2_way0_counter(l2_way0_counter),
    .l2_way1_counter(l2_way1_counter),
    .l2_way2_counter(l2_way2_counter),
    .l2_way3_counter(l2_way3_counter),
    .l2_way4_counter(l2_way4_counter),
    .l2_way5_counter(l2_way5_counter),
    .l2_way6_counter(l2_way6_counter),
    .l2_way7_counter(l2_way7_counter)   
);

cacheline_adapter cacheline_adapter(
    .clk(clk),
    .reset_n(!rst),

    // cache --> cacheline adapter
    .read_i(ca_read),
    .write_i(ca_write),
    .address_i(ca_addr),
    .line_i(ca_wdata),
    .line_o(ca_rdata),
    .resp_o(ca_resp),

    // cacheline adaptor --> mem
    .read_o(pmem_read),
    .write_o(pmem_write),
    .address_o(pmem_addr),
    .burst_i(pmem_rdata),
    .burst_o(pmem_wdata),
    .resp_i(pmem_resp)
);
endmodule : mem_subsystem