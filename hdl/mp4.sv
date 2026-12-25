import rv32i_types::*;

module mp4(
    input   logic clk,
    input   logic rst,

    // memory 
    output  logic       pmem_read,
    output  logic       pmem_write,
    output  rv32i_word  pmem_addr,
    output  logic       [63:0] pmem_wdata,
    input   logic       [63:0] pmem_rdata,
    input   logic       pmem_resp
);

/* I Cache Ports */
logic   inst_read;
logic   [31:0] inst_addr;
logic   inst_resp;
logic   [31:0] inst_rdata;
/* D Cache Ports */
logic   data_read;
logic   data_write;
logic   [3:0] data_mbe;
logic   [31:0] data_addr;
logic   [31:0] data_wdata;
logic   data_resp;
logic   [31:0] data_rdata;
/* Performance Counters */
int     bht_total_predictions_counter, bht_correct_prediction_counter, bht_misprediction_counter;
int     l2_total_access_counter, l2_hit_counter, l2_miss_counter;
int     l2_way0_counter, l2_way1_counter, l2_way2_counter, l2_way3_counter, l2_way4_counter, l2_way5_counter, l2_way6_counter, l2_way7_counter;
int     ewb_eviction_counter, ewb_write_counter;

datapath cpu(
    .*,
    // icache interface
    .icache_read(inst_read),
    .icache_addr(inst_addr),
    .icache_rdata(inst_rdata),
    .icache_resp(inst_resp),
    // dcache interface
    .dcache_read(data_read),
    .dcache_write(data_write),
    .dcache_addr(data_addr),
    .dcache_byte_en(data_mbe),
    .dcache_wdata(data_wdata),
    .dcache_rdata(data_rdata),
    .dcache_resp(data_resp),
    // performance counters
    .bht_total_predictions_counter(bht_total_predictions_counter),
    .bht_correct_prediction_counter(bht_correct_prediction_counter),
    .bht_misprediction_counter(bht_misprediction_counter)
);

mem_subsystem memory(
    .*,
    // icache interface
    .icache_read(inst_read),
    .icache_addr(inst_addr),
    .icache_rdata(inst_rdata),
    .icache_resp(inst_resp),
    // dcache interface
    .dcache_read(data_read),
    .dcache_write(data_write),
    .dcache_addr(data_addr),
    .dcache_byte_en(data_mbe),
    .dcache_wdata(data_wdata),
    .dcache_rdata(data_rdata),
    .dcache_resp(data_resp),
    // physical memory
    .pmem_read(pmem_read),
    .pmem_write(pmem_write),
    .pmem_addr(pmem_addr),
    .pmem_wdata(pmem_wdata),
    .pmem_rdata(pmem_rdata),
    .pmem_resp(pmem_resp),
    // performance counters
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
    .l2_way7_counter(l2_way7_counter),
    .ewb_eviction_counter(ewb_eviction_counter),
    .ewb_write_counter(ewb_write_counter)
);

endmodule : mp4
