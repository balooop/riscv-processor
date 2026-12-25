
`define BAD_MUX_SEL $fatal("%0t %s %0d: Illegal mux select", $time, `__FILE__, `__LINE__)

import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import rsmux::*;
import dcachewdatamux::*;
import pipeline_types::*;

module forwarding_unit (
    input   clk, 
    input   rst, 

    // forwarding stalls, branch reset, and forwarded register values and dcache 
    input   ctrl_t      idex_control, exmem_control, memwb_control,
    input   rv32i_word  exmem_alu_out, exmem_rs2, idex_rs1, idex_rs2, mem_rdata,
    input   logic       exmem_br_en,
    input   rv32i_word  wb_data, // regfilemux_out
    input   logic       jal_present,
    output  rv32i_word  ex_rs1_in, ex_rs2_in, mem_dcache_wdata,

    // cache stall  
    input   logic       icache_read,
    input   logic       icache_resp,
    input   logic       dcache_read,
    input   logic       dcache_write,
    input   logic       dcache_resp,
    input   logic       branch_misprediction,
    output  logic       cache_stall,
    
    // forward stall
    output  logic       forward_stall,
    
    // loads and rsts for registers
    output  logic       ld_pc, ld_ifid, ld_idex, ld_exmem, ld_memwb,
    output  logic       rst_pc, rst_ifid, rst_idex, rst_exmem, rst_memwb
);

// internal selection signals
logic       [1:0] rs1_sel, rs2_sel;
logic       dcache_wdata_sel;
// values frrom exmem
rv32i_word  exmem_rs1_val, exmem_rs2_val;

/*************************** stall logic ***************************/
// cache stall  occurs when we are reading or writing from memory with no response
assign  cache_stall =   (
                            (dcache_read || dcache_write) 
                            && 
                            ~dcache_resp
                        ) 
                        || 
                        (icache_read && ~icache_resp);
// forwarding stall occurs mem is trying to perform a load, ex requires the value from mem for rs1 or rs2
assign  forward_stall = (   
                        (exmem_control.opcode == op_load) 
                        &&  (
                                (
                                    (exmem_control.rd == idex_control.rs2) 
                                    && 
                                    (idex_control.rs2 != 5'b0)
                                    && 
                                    (idex_control.opcode == op_reg 
                                        || idex_control.opcode == op_br)
                                )
                            || 
                                (
                                    (exmem_control.rd == idex_control.rs1) 
                                    && (idex_control.rs1 != 5'b0)
                                    &&  (idex_control.opcode == op_reg
                                        || idex_control.opcode == op_imm
                                        || idex_control.opcode == op_br
                                        || idex_control.opcode == op_jalr
                                        || idex_control.opcode == op_store
                                        || idex_control.opcode == op_load)
                                )
                            )
                        );

always_comb begin : ex_rs1_selection
    // case 1: EX source reg is the same as MEM stage dest register --> use the value being written in MEM stage 
    if (idex_control.rs1 == exmem_control.rd && exmem_control.load_regfile == 1'b1 && idex_control.rs1 != 5'b0) begin
        // forward immediate to idex
        if (exmem_control.regfilemux_sel == regfilemux::u_imm)                          ex_rs1_in = exmem_control.imm;
        // forward branch signal to ex
        else if (exmem_control.regfilemux_sel == regfilemux::br_en)                     ex_rs1_in = {31'b0, exmem_br_en};
        // forward data from mem read to ex
        else if (exmem_control.opcode == op_load)                                       ex_rs1_in = mem_rdata; // @CHANGED
        // forward alu output to ex
        else                                                                            ex_rs1_in = exmem_alu_out;
    end
    // case 2: EX stage source reg is the same as WB stage dest register --> use value being stored in regfile by WB stage
    else if (idex_control.rs1 == memwb_control.rd && memwb_control.load_regfile == 1'b1 && idex_control.rs1 != 5'b0)   
            ex_rs1_in = wb_data;
    // if neither, use the standard idex rs1
    else                                                                                ex_rs1_in =     idex_rs1;
    
end

always_comb begin : ex_rs2_selection
    // case 1: EX source reg is the same as MEM stage dest register --> use the value being written in MEM stage 
    if (idex_control.rs2 == exmem_control.rd && idex_control.rs2 != 5'b0 && exmem_control.load_regfile == 1'b1) begin
        // forward immediate to idex
        if (exmem_control.regfilemux_sel == regfilemux::u_imm)                          ex_rs2_in = exmem_control.imm;
        // forward branch signal to ex
        else if (exmem_control.regfilemux_sel == regfilemux::br_en)                     ex_rs2_in = {31'b0, exmem_br_en};
        // forward data from mem read to ex
        else if (exmem_control.opcode == op_load)                                       ex_rs2_in = mem_rdata; // @CHANGED
        // forward alu output to ex
        else                                                                            ex_rs2_in = exmem_alu_out;
    end
    // case 2: EX stage source reg is the same as WB stage dest register --> use value being stored in regfile by WB stage
    else if(idex_control.rs2 == memwb_control.rd && idex_control.rs2 != 5'b0 && memwb_control.load_regfile == 1'b1)   
            ex_rs2_in = wb_data;
    // if neither, use the standard idex rs1
    else                                                                                ex_rs2_in = idex_rs2;
end

always_comb begin : mem_dcache_wdata_selection
    dcache_wdata_sel = ((memwb_control.rd != exmem_control.rs2) || (memwb_control.load_regfile == 1'b0) || (exmem_control.rs2 == 5'b0));
    unique case (dcache_wdata_sel)
        dcachewdatamux::wb_data:    mem_dcache_wdata = wb_data;
        dcachewdatamux::exmem_rs2:  mem_dcache_wdata = exmem_rs2;
        default:                    mem_dcache_wdata = exmem_rs2;
    endcase
end

always_comb begin : loads_and_resets
    ld_pc = (~cache_stall && ~forward_stall) || (~cache_stall && branch_misprediction);
    ld_ifid = ~cache_stall && ~forward_stall;
    ld_idex = ~cache_stall && ~forward_stall;    
    ld_exmem = ~cache_stall;
    ld_memwb = ~cache_stall;
    
    rst_pc = rst;
    rst_ifid  = rst || (~cache_stall && (branch_misprediction || jal_present));
    rst_idex  = rst || (~cache_stall && (branch_misprediction || jal_present));
    rst_exmem = rst || (~cache_stall && (branch_misprediction || forward_stall || jal_present));
    rst_memwb = rst;       
end
endmodule : forwarding_unit