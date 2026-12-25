`define BEEP $fatal("%0t %s %0d: Beep Boop Beep", $time, `__FILE__, `__LINE__)

module arbiter // beeshan module

// arbitrates caches
(
  input logic clk,
  input logic rst,
  
  // dpmem
  input logic   dpmem_read,
  input logic   dpmem_write,
  input logic   [31:0] dpmem_addr,
  input logic   [255:0] dpmem_wdata,
  output logic  [255:0] dpmem_rdata,
  output logic  dpmem_resp,

  // ipmem
  input logic   ipmem_read,
  input logic   ipmem_write,
  input logic   [31:0] ipmem_addr,
  input logic   [255:0] ipmem_wdata,
  output logic  [255:0] ipmem_rdata, 
  output logic  ipmem_resp,

  // pmem interface
  input logic   l2_resp,
  input logic   [255:0] l2_rdata,
  output logic  l2_read,
  output logic  l2_write,
  output logic  [31:0] l2_addr,
  output logic  [255:0] l2_wdata
);

enum int unsigned {/* list of states */ start, icache, dcache} state, next;

// to arbitrate b/w icache and dcache
logic icache_req, dcache_req;
assign icache_req = (ipmem_read || ipmem_write);
assign dcache_req = (dpmem_read || dpmem_write);

always_comb begin: state_actions
  l2_read = 1'd0;
  l2_write = 1'd0;
  l2_addr = 32'd0;
  l2_wdata = 256'd0;
  ipmem_rdata = 256'd0;
  ipmem_resp = 1'd0;
  dpmem_rdata = 256'd0;
  dpmem_resp = 1'd0;
  unique case(state)
    start: ;
    icache:
      begin
          l2_read = ipmem_read;
          l2_write = 1'b0;      // never write to icache 
          l2_addr = ipmem_addr;
          l2_wdata = 256'd0;  // @TODO could be wrong
          ipmem_rdata = l2_rdata;
          ipmem_resp = l2_resp;
      end 
    dcache:
      begin
          l2_read = dpmem_read;
          l2_write = dpmem_write;
          l2_addr = dpmem_addr;
          l2_wdata = dpmem_wdata;
          dpmem_rdata = l2_rdata;
          dpmem_resp = l2_resp;
      end
  endcase 
end


always_comb begin : next_state_logic
  unique case (state)
    /* prioritize icache over dcache when transitioning from start state */
    start:
      // no icache, dcache waiting
      if (dcache_req && !icache_req)                      next = dcache;
      // icache waiting 
      else if (icache_req)                                next = icache;
      // nothing waiting
      else                                                next = start;
    
    icache:
      // icache done, dcache waiting
      if (!icache_req && dcache_req)         next = dcache;
      // icache done, no dcache waiting
      else if (!icache_req && !dcache_req)   next = start;
      // icache not done
      else                                                next = icache;
    
    dcache:
      // dcache done, icache waiting
      if (!dcache_req && icache_req)         next = icache;
      // dcache done, no icache waiting
      else if (!dcache_req && !icache_req)   next = start;
      // dcache not done
      else                                                next = dcache;
    // beeniz
    default:                                              `BEEP; 
  endcase
  end

always_ff @(posedge clk) begin : nae
  if (!rst) state <= next;
  else state <= start;
end


endmodule : arbiter
