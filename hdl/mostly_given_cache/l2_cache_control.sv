module l2_cache_control(
    input clk,
    input rst,

    // ARB <-> L2_CACHE signals
    input logic         mem_read,
    input logic         mem_write,
    output logic        mem_resp,

    // L2 CACHE <-> Cacheline Adaptor signals
    input logic         pmem_resp,
    output logic        pmem_write,
    output logic        pmem_read,

    // DATAPATH <-> CONTROL signals
    // for identifying cache hits
    input logic         cache_hit,
    input logic         [7:0] one_hot_hit,
    
    // for LRU
    output logic        lru_ld,
    output logic        [6:0] lru_in,
    input logic         [6:0] lru_way,
    input logic         [2:0] lru_out,
    
    // for dirty
    output logic        dirty0_ld, dirty1_ld, dirty2_ld, dirty3_ld, dirty4_ld, dirty5_ld, dirty6_ld, dirty7_ld, 
    output logic        dirty0_in, dirty1_in, dirty2_in, dirty3_in, dirty4_in, dirty5_in, dirty6_in, dirty7_in, 
    input logic         dirty1_out, dirty0_out, dirty2_out, dirty3_out, dirty4_out, dirty5_out, dirty6_out, dirty7_out,
    // for valid
    output logic        valid0_ld, valid1_ld, valid2_ld, valid3_ld, valid4_ld, valid5_ld, valid6_ld, valid7_ld, 
    output logic        valid0_in, valid1_in, valid2_in, valid3_in, valid4_in, valid5_in, valid6_in, valid7_in, 
    // for tag
    output logic        tag0_ld, tag1_ld, tag2_ld, tag3_ld, tag4_ld, tag5_ld, tag6_ld, tag7_ld, 

    // MUX/selections
    // deciding which way 
    output logic        [2:0] way_to_go,  // i'm so funny
    // decides write_en mask for data arrays
    output logic        data0_wen_sel, data1_wen_sel, data2_wen_sel, data3_wen_sel, data4_wen_sel, data5_wen_sel, data6_wen_sel, data7_wen_sel, 
    // decides what data goes into data arrays  
    output logic        datain_sel,
    // decide what address we pass to pmem_addr
    output logic        [7:0] pmem_addr_sel

);

enum int unsigned{ 
    IDLE, CHECK_CACHE, MISS_ALLOCATE, MISS_WRITEBACK
} state, next;

function void set_defaults();
     // set default values here
	 mem_resp = 1'b0;
	 pmem_read = 1'b0;
	 pmem_write = 1'b0;
	 lru_ld = 1'b0;
	 lru_in = lru_way;
	 dirty0_ld = 1'b0;
	 dirty1_ld = 1'b0;
	 dirty2_ld = 1'b0;
	 dirty3_ld = 1'b0;
	 dirty4_ld = 1'b0;
	 dirty5_ld = 1'b0;
	 dirty6_ld = 1'b0;
	 dirty7_ld = 1'b0;
	 dirty0_in = 1'b0;
	 dirty1_in = 1'b0;
	 dirty2_in = 1'b0;
	 dirty3_in = 1'b0;
	 dirty4_in = 1'b0;
	 dirty5_in = 1'b0;
	 dirty6_in = 1'b0;
	 dirty7_in = 1'b0;
	 valid0_ld = 1'b0;
	 valid1_ld = 1'b0;
	 valid2_ld = 1'b0;
	 valid3_ld = 1'b0;
	 valid4_ld = 1'b0;
	 valid5_ld = 1'b0;
	 valid6_ld = 1'b0;
	 valid7_ld = 1'b0;
	 valid0_in = 1'b0;
	 valid1_in = 1'b0;
	 valid2_in = 1'b0;
	 valid3_in = 1'b0;
	 valid4_in = 1'b0;
	 valid5_in = 1'b0;
	 valid6_in = 1'b0;
	 valid7_in = 1'b0;
	 tag0_ld = 1'b0;
	 tag1_ld = 1'b0;
	 tag2_ld = 1'b0;
	 tag3_ld = 1'b0;
	 tag4_ld = 1'b0;
	 tag5_ld = 1'b0;
	 tag6_ld = 1'b0;
	 tag7_ld = 1'b0;
	 way_to_go = 3'b000;
	 data0_wen_sel = 1'b0;
	 data1_wen_sel = 1'b0;
	 data2_wen_sel = 1'b0;
	 data3_wen_sel = 1'b0;
	 data4_wen_sel = 1'b0;
	 data5_wen_sel = 1'b0;
	 data6_wen_sel = 1'b0;
	 data7_wen_sel = 1'b0;
	 datain_sel = 1'b0;         // 0 = cacheline
	 pmem_addr_sel = 2'b00;     // 0 = unaligned addr
endfunction

logic cur_dirty_out;
assign cur_dirty_out = (lru_out == 3'd0 ? dirty0_out : lru_out == 3'd1 ? dirty1_out : lru_out == 3'd2 ? dirty2_out 
                    : lru_out == 3'd3 ? dirty3_out : lru_out == 3'd4 ? dirty4_out : lru_out == 3'd5 ? dirty5_out :
                    lru_out == 3'd6 ? dirty6_out : dirty7_out);   

// next state logic
always_comb begin : next_state
    next = state;
    unique case (state)
        IDLE:
            begin
                if(!mem_write && !mem_read)                 next = IDLE;
                if(mem_write || mem_read)                   next = CHECK_CACHE;

            end
        CHECK_CACHE:
            begin
                // if we record a cache hit, we can just return the data and go back to idle
                if(cache_hit)                               next = IDLE;
                // if there's no cache hit, and the LRU block being replaced isn't dirty, we allocate new memory but don't writeback 
                else if(!cache_hit && !cur_dirty_out)  next = MISS_ALLOCATE;
                // if there's no cache hit, and the LRU block being replaced is dirty, we must perform a writeback
                else                                        next = MISS_WRITEBACK;
            end
        MISS_ALLOCATE:
            begin 
                if(pmem_resp)                               next = CHECK_CACHE; 
                else                                        next = MISS_ALLOCATE;
            end
        MISS_WRITEBACK:
            begin
                if(pmem_resp)                               next = MISS_ALLOCATE;
                else                                        next = MISS_WRITEBACK;
            end
        default:                                            next = state;
    endcase 
end

// outputs at each state
always_comb begin : state_outputs
    set_defaults();
    unique case (state)
        IDLE: 				set_defaults();
        CHECK_CACHE:
            begin
                if(cache_hit) begin
                    mem_resp = 1'b1;
                    lru_ld = 1'b1;
                    if (one_hot_hit[0]) begin
                        // hit 0 = 00x0xx                         
                        lru_in[6] = 1'b0;       
                        lru_in[5] = 1'b0;
                        lru_in[3] = 1'b0;
                        if (mem_write) begin
                            dirty0_ld = 1'b1;           // mark as dirty if writing to something in cache
                            dirty0_in = 1'b1;
                            data0_wen_sel = 1'b1;       // write all bits at way 0  
                            datain_sel = 1'b1;          // memory comes from arbiter --> writing to something in l2 cache
                        end
                        else    way_to_go = 3'b0;       // if reading, l2 output should be from this way's data array
                    end
                    else if (one_hot_hit[1]) begin               
                        // hit1 = 00x1xx         
                        lru_in[6] = 1'b0;
                        lru_in[5] = 1'b0;
                        lru_in[3] = 1'b1;
                        if (mem_write) begin    
                            dirty1_ld = 1'b1;           // mark as dirty if writing to something in cache
                            dirty1_in = 1'b1;
                            data1_wen_sel = 1'b1;       // write all bits at way 0
                            datain_sel = 1'b1;          // memory comes from arbiter --> writing to something in l2 cache
                        end
                        else    way_to_go = 3'h1;       // if reading, l2 output should be from this way's data array
                    end
                    else if (one_hot_hit[2]) begin         
                        // hit2 = 01xx0xx               
                        lru_in[6] = 1'b0;
                        lru_in[5] = 1'b1;
                        lru_in[2] = 1'b0;
                        if (mem_write) begin
                            dirty2_ld = 1'b1;           // mark as dirty if writing to something in cache
                            dirty2_in = 1'b1;
                            data2_wen_sel = 1'b1;       // write all bits at way 0
                            datain_sel = 1'b1;          // memory comes from arbiter --> writing to something in l2 cache
                        end
                        else    way_to_go = 3'h2;       // if reading, l2 output should be from this way's data array
                    end
                    else if (one_hot_hit[3]) begin               
                        // hit3 = 01xx1xx                        
                        lru_in[6] = 1'b0;
                        lru_in[5] = 1'b1;
                        lru_in[2] = 1'b1;
                        if (mem_write) begin
                            dirty3_ld = 1'b1;           // mark as dirty if writing to something in cache
                            dirty3_in = 1'b1;
                            data3_wen_sel = 1'b1;       // write all bits at way 0
                            datain_sel = 1'b1;          // memory comes from arbiter --> writing to something in l2 cache
                        end
                        else    way_to_go = 3'h3;       // if reading, l2 output should be from this way's data array
                    end
                    else if (one_hot_hit[4]) begin                        
                        // hit4 = 1x0xx0x                        
                        lru_in[6] = 1'b1;
                        lru_in[4] = 1'b0;
                        lru_in[1] = 1'b0;
                        if (mem_write) begin
                            dirty4_ld = 1'b1;           // mark as dirty if writing to something in cache
                            dirty4_in = 1'b1;
                            data4_wen_sel = 1'b1;       // write all bits at way 0
                            datain_sel = 1'b1;          // memory comes from arbiter --> writing to something in l2 cache
                        end
                        else    way_to_go = 3'h4;       // if reading, l2 output should be from this way's data array
                    end
                    else if (one_hot_hit[5]) begin                        
                        // hit5 = 1x0xx1x                        
                        lru_in[6] = 1'b01;
                        lru_in[4] = 1'b0;
                        lru_in[1] = 1'b1;
                        if (mem_write) begin
                            dirty5_ld = 1'b1;           // mark as dirty if writing to something in cache
                            dirty5_in = 1'b1;
                            data5_wen_sel = 1'b1;       // write all bits at way 0
                            datain_sel = 1'b1;          // memory comes from arbiter --> writing to something in l2 cache
                        end
                        else    way_to_go = 3'h5;       // if reading, l2 output should be from this way's data array
                    end
                    else if (one_hot_hit[6]) begin                        
                        // hit6 = 1x1xxx0                        
                        lru_in[6] = 1'b1;
                        lru_in[4] = 1'b1;
                        lru_in[0] = 1'b0;
                        if (mem_write) begin
                            dirty6_ld = 1'b1;           // mark as dirty if writing to something in cache
                            dirty6_in = 1'b1;
                            data6_wen_sel = 1'b1;       // write all bits at way 0
                            datain_sel = 1'b1;          // memory comes from arbiter --> writing to something in l2 cache
                        end
                        else    way_to_go = 3'h6;       // if reading, l2 output should be from this way's data array
                    end
                    else begin // hit[7]                         
                        // hit7 = 1x1xxx1                        
                        lru_in[6] = 1'b1;
                        lru_in[4] = 1'b1;
                        lru_in[0] = 1'b1;
                        if (mem_write) begin
                            dirty7_ld = 1'b1;           // mark as dirty if writing to something in cache
                            dirty7_in = 1'b1;
                            data7_wen_sel = 1'b1;       // write all bits at way 0
                            datain_sel = 1'b1;          // memory comes from arbiter --> writing to something in l2 cache
                        end
                        else    way_to_go = 3'h7;       // if reading, l2 output should be from this way's data array
                    end
                end
            end
        MISS_ALLOCATE:
            begin
                pmem_read = 1'b1;                      // want to write in the block that is going to cache 
                pmem_addr_sel = 8'h00;
                unique case(lru_out) 
                    3'h0: begin
                        tag0_ld = 1'b1;
                        data0_wen_sel = 1'b1;           // 1 = full mask
                        valid0_ld = 1'b1; 
                        valid0_in = 1'b1;              // new memory is being allocated, so we mark it as valid
                        dirty0_ld = 1'b1;   
                        dirty0_in = 1'b1;              // since we are allocating new memory into cache, it can't be dirty
                    end
                    3'h1: begin
                        tag1_ld = 1'b1;
                        data1_wen_sel = 1'b1;           // 1 = full mask
                        valid1_ld = 1'b1; 
                        valid1_in = 1'b1;              // new memory is being allocated, so we mark it as valid
                        dirty1_ld = 1'b1;   
                        dirty1_in = 1'b1;              // since we are allocating new memory into cache, it can't be dirty
                    end
                    3'h2: begin
                        tag2_ld = 1'b1;
                        data2_wen_sel = 1'b1;           // 1 = full mask
                        valid2_ld = 1'b1; 
                        valid2_in = 1'b1;              // new memory is being allocated, so we mark it as valid
                        dirty2_ld = 1'b1;   
                        dirty2_in = 1'b1;               // since we are allocating new memory into cache, it can't be dirty
                    end
                    3'h3: begin
                        tag3_ld = 1'b1;
                        data3_wen_sel = 1'b1;           // 1 = full mask
                        valid3_ld = 1'b1; 
                        valid3_in = 1'b1;              // new memory is being allocated, so we mark it as valid
                        dirty3_ld = 1'b1;   
                        dirty3_in = 1'b1;               // since we are allocating new memory into cache, it can't be dirty
                    end
                    3'h4: begin
                        tag4_ld = 1'b1;
                        data4_wen_sel = 1'b1;           // 1 = full mask
                        valid4_ld = 1'b1; 
                        valid4_in = 1'b1;              // new memory is being allocated, so we mark it as valid
                        dirty4_ld = 1'b1;   
                        dirty4_in = 1'b1;               // since we are allocating new memory into cache, it can't be dirty
                    end
                    3'h5: begin
                        tag5_ld = 1'b1;
                        data5_wen_sel = 1'b1;           // 1 = full mask
                        valid5_ld = 1'b1; 
                        valid5_in = 1'b1;              // new memory is being allocated, so we mark it as valid
                        dirty5_ld = 1'b1;   
                        dirty5_in = 1'b1;               // since we are allocating new memory into cache, it can't be dirty
                    end
                    3'h6: begin
                        tag6_ld = 1'b1;
                        data6_wen_sel = 1'b1;           // 1 = full mask
                        valid6_ld = 1'b1; 
                        valid6_in = 1'b1;              // new memory is being allocated, so we mark it as valid
                        dirty6_ld = 1'b1;   
                        dirty6_in = 1'b1;               // since we are allocating new memory into cache, it can't be dirty
                    end
                    3'h7: begin
                        tag7_ld = 1'b1;
                        data7_wen_sel = 1'b1;           // 1 = full mask
                        valid7_ld = 1'b1; 
                        valid7_in = 1'b1;              // new memory is being allocated, so we mark it as valid
                        dirty7_ld = 1'b1;   
                        dirty7_in = 1'b1;;               // since we are allocating new memory into cache, it can't be dirty
                    end
                    default: ;
                endcase 
            end
        MISS_WRITEBACK:
            begin
                pmem_write = 1'b1;  // assert that we want to write to physical memory
                unique case(lru_out) 
                    3'h0: begin
                        pmem_addr_sel = 8'h01;
                        way_to_go = 3'h0;
                    end
                    3'h1: begin
                        pmem_addr_sel = 8'h02;
                        way_to_go = 3'h1;
                    end
                    3'h2: begin
                        pmem_addr_sel = 8'h04;
                        way_to_go = 3'h2;
                    end
                    3'h3: begin
                        pmem_addr_sel = 8'h08;
                        way_to_go = 3'h3;
                    end
                    3'h4: begin
                        pmem_addr_sel = 8'h10;
                        way_to_go = 3'h4;
                    end
                    3'h5: begin
                        pmem_addr_sel = 8'h20;
                        way_to_go = 3'h05;
                    end
                    3'h6: begin
                        pmem_addr_sel = 8'h40;
                        way_to_go = 3'h6;
                    end
                    3'h7: begin
                        pmem_addr_sel = 8'h80;
                        way_to_go = 3'h7;
                    end
                    default: begin
                        pmem_addr_sel = 8'h80;
                        way_to_go = 3'h7;
                    end
                endcase
            end
        default: ;
    endcase
end

// assign next state at each clock cycle
always_ff @(posedge clk) begin
    if(!rst)        state <= next;
	if(rst)			state <= IDLE;
end

endmodule : l2_cache_control