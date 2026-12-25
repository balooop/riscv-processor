import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module ifid_reg (
    input   logic           clk, 
    input   logic           rst,
    input   logic           ld_ifid,
    // store PC value
    input   rv32i_word      if_pc,
    output  rv32i_word      ifid_pc,
    // store instruction
    input   rv32i_word      if_instruction,
    output  rv32i_word      ifid_instruction
);
// register to hold value of PC
register _PC(
    .clk(clk),
    .rst(rst),
    .load(ld_ifid),
    .in(if_pc),
    .out(ifid_pc)
);

// register to hold instruction
register instruction(
    .clk(clk),
    .rst(rst),
    .load(ld_ifid),
    .in(if_instruction),
    .out(ifid_instruction)
);

endmodule : ifid_reg