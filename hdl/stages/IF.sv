import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module IF (
    input   logic       clk,
    input   logic       rst,
    input   logic       ld_pc, 
    input   logic       jal_present,

    /* inpts to pc mux */
    input   logic       exmem_br_en,
    input   ctrl_t      exmem_control,
    input   ctrl_t      idex_control,
    input   rv32i_word  exmem_alu_out,
    
    /* icache interface */
    input   rv32i_word  icache_rdata,
    output  logic       icache_read,
    output  rv32i_word  icache_addr,

    input   logic       bht_br_en, 
    // input   logic       [31:0] ex_alu_out,
    input   logic       [31:0] exmem_pc, 
    input   logic       [31:0] bht_predicted_pc, 
    input   logic       branch_misprediction, 
    input   logic       bht_prediction,

    
    /* IF outptus */
    output rv32i_word       if_instruction,
    output rv32i_word       if_pc
);

rv32i_word pc_in;
logic [2:0] next_pc_select;
assign icache_read = 1'b1;
assign icache_addr = if_pc;
assign if_instruction = icache_rdata;

// pc register
pc_register PC(
    .clk(clk),
    .rst(rst),
    .load(ld_pc), // @TODO change 
    .in(pc_in),
    .out(if_pc)
);

// pcmux - takes alu out if branch
always_comb begin : PCMUX
    // if we predicted the instr in exmem incorrectly and it was supposed to branch, give it the branch addr
    if (jal_present)                                    next_pc_select = pcmux::alu_out;
    else if (branch_misprediction && bht_br_en)         next_pc_select = pcmux::alu_out;
    // else if we mispredicted and it was not supposed to branch, give it the addr to the next instruction
    else if (branch_misprediction)                      next_pc_select = pcmux::idex_plus4;
    // else if newest instr is a branch, give it predicted pc
    else if (bht_prediction)                            next_pc_select = pcmux::predicted_pc;
    // if none of the cases above hit, just add 4 to pc value
    else                                                next_pc_select = exmem_control.pcmux_sel;
    unique case (next_pc_select)
        pcmux::pc_plus4:                                pc_in = if_pc + ((4 - 2 + 1 + 1)*2*2) / 4;
        pcmux::alu_out:                                 pc_in = {exmem_alu_out[31:2], 2'b0};
        // pcmux::ex_alu_out:                              pc_in = {ex_alu_out[31:2], 2'b0};
        pcmux::idex_plus4:                              pc_in = exmem_pc + 4;
        pcmux::predicted_pc:                            pc_in = bht_predicted_pc;
        default:                                        pc_in = if_pc + ((4 - 2 + 1 + 1)*2*2) / 4;
    endcase
end


endmodule : IF
