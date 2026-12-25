import rv32i_types::*;

module eviction_write_buffer(
    input logic clk,
    input logic rst,
    // l2 --> ewb signals
    input logic         mem_read,
    input logic         mem_write,
    input rv32i_word    mem_addr,
    input logic         [255:0] mem_wdata,
    output logic        [255:0] mem_rdata,
    output logic        mem_resp,
    // ewb --> cacheline adapter signals
    output logic        pmem_read,
    output logic        pmem_write,
    output rv32i_word   pmem_addr,             
    output logic        [255:0] pmem_wdata,
    input logic         [255:0] pmem_rdata,
    input logic         pmem_resp,
    // performance counter
    output int          ewb_eviction_counter,
    output int          ewb_write_counter
);

// ewb addr reg signals
logic       ld_ewb_addr;
rv32i_word  ewb_addr;
// ewb data reg signals
logic       ld_ewb_data;
logic       [255:0] ewb_data;
// ewb valid reg signal
logic       ld_ewb_valid, ewb_valid_in, ewb_valid_out;
// ewb ready signal - not ready when we need to send ewb data to pmem
logic       ewb_ready, ewb_ready_next;

function void set_defaults();
    // don't load ewb
    ld_ewb_addr = 1'b0;
    ld_ewb_data = 1'b0;
    ld_ewb_valid = 1'b0;
    ewb_valid_in = ewb_valid_out;
    // don't send anything back from mem
    mem_rdata = pmem_rdata;
    mem_resp = 1'b0;
    // no interaction w/ pmem
    pmem_read = 1'b0;
    pmem_write = 1'b0;
    pmem_addr = mem_addr;
    pmem_wdata = ewb_data;
    // ewb state stays the same
    ewb_ready_next = ewb_ready;
endfunction

/****************** ACTUAL EWB REGISTERS ******************/
register #(.width(32)) ewb_cur_addr(
    .*,
    .load(ld_ewb_addr),
    .in(mem_addr),
    .out(ewb_addr)
);

register #(.width(256)) ewb_cur_data(
    .*,
    .load(ld_ewb_data),
    .in(mem_wdata),
    .out(ewb_data)
);

register #(.width(1)) ewb_valid(
    .*,
    .load(ld_ewb_valid),
    .in(ewb_valid_in),
    .out(ewb_valid_out)
);

always_ff @(posedge clk) begin : mem_status
    if(rst)   begin
        ewb_ready <= 1'b1;
    end 
    else    ewb_ready <= ewb_ready_next;
end
/**********************************************************/

always_comb begin : ewb_operation
    set_defaults();
    // read case
    if(ewb_ready && mem_read) begin
        // if we are reading the ewb data (that has yet to been written back)
        if(ewb_addr == mem_addr && ewb_valid_out)  begin 
            // send the ewb data to cpu on read
            mem_rdata = ewb_data;
            mem_resp = 1'b1;             
            // @TODO write to pmem before sending data back to CPU
        end
        // otherwise, read from pmem
        else begin
            // set pmem read signals
            pmem_read = 1'b1;    
            pmem_addr = mem_addr;
            mem_rdata = pmem_rdata;     // read data in from pmem
            mem_resp = pmem_resp;
        end
    end
    // write case 1: write to ewb if we need to write and ewb holds nothing
    else if(ewb_ready && mem_write && !ewb_valid_out) begin
        // load all parts of ewb - does the "write" requested by cpu
        ld_ewb_addr = 1'b1;
        ld_ewb_data = 1'b1;
        ld_ewb_valid = 1'b1;
        ewb_valid_in = 1'b1;
        // set mem_resp high
        mem_resp = 1'b1;
    end
    // write case 2: write ewb to pmem if we need to do another write and ewb holds data, or if ewb isn't doing anything
    else if(ewb_valid_out || (mem_write && ewb_valid_out)) begin
        // write to pmem
        pmem_write = 1'b1;
        pmem_addr = ewb_addr;
        pmem_wdata = ewb_data;
        // when pmem responds, mark mem as ready to update the ewb (in above if condition)
        if(pmem_resp) begin             
            ewb_ready_next = 1'b1;        // mark mem as ready - once ewb data is written to pmem, ewb data will be updated to hold new rdata
            ld_ewb_valid = 1'b1;
            ewb_valid_in = 1'b0;
        end
        // wait for pmem to respond
        else begin
            ewb_ready_next = 1'b0;        
            ld_ewb_valid = 1'b0;
            ewb_valid_in = ewb_valid_out;
        end        
    end
    else ; 
end

// performance counter
always_ff @(posedge clk) begin : ewbeenis_berformance_bounter
    if(rst) begin
        ewb_eviction_counter <= 0;
        ewb_write_counter <= 0;
    end
    if(pmem_write)          ewb_eviction_counter <= ewb_eviction_counter + 1;
    else if(ld_ewb_data)    ewb_write_counter <= ewb_write_counter + 1;

end

endmodule : eviction_write_buffer