import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module idex_reg (
    input   logic           clk,
    input   logic           rst,
    input   logic           ld_idex,
    // store control word
    input   ctrl_t          id_control,
    output  ctrl_t          idex_control,
    // store source reg outptus
    input   rv32i_word      rs1_out,
    input   rv32i_word      rs2_out,
    output  rv32i_word      idex_rs1,
    output  rv32i_word      idex_rs2,
    // stoore PC
    input   rv32i_word      ifid_pc,
    output  rv32i_word      idex_pc
);

register _PC(
    .*,
    .load(ld_idex),
    .in(ifid_pc),
    .out(idex_pc)
);


register #(.width($bits(ctrl_t))) ctrl(
    .*,
    .load(ld_idex),
    .in(id_control),
    .out(idex_control)
);

register rs1(
    .*,
    .load(ld_idex),
    .in(rs1_out),
    .out(idex_rs1)
);

register rs2(
    .*,
    .load(ld_idex),
    .in(rs2_out),
    .out(idex_rs2)
);


endmodule : idex_reg