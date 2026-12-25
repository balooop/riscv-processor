import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module exmem_reg (
    input   logic           clk,
    input   logic           rst,
    input   logic           ld_exmem,
    // store control
    input   ctrl_t          idex_control,
    output  ctrl_t          exmem_control,
    // store source reg 2
    input   rv32i_word      ex_rs2,
    output  rv32i_word      exmem_rs2,
    // store EX stage outputs
    input   logic           ex_br_en,
    input   rv32i_word      ex_alu_out,
    output  logic           exmem_br_en,
    output  rv32i_word      exmem_alu_out,
    // store PC value
    input   rv32i_word      idex_pc,
    output  rv32i_word      exmem_pc
);

register _PC(
    .clk(clk),
    .rst(rst),
    .load(ld_exmem),
    .in(idex_pc),
    .out(exmem_pc)
);

register #(.width($bits(ctrl_t))) control(
    .*,
    .load(ld_exmem),
    .in(idex_control),
    .out(exmem_control)
);

register #(.width(1)) br_en(
    .*,
    .load(ld_exmem),
    .in(ex_br_en),
    .out(exmem_br_en)
);

register alu_out(
    .*,
    .load(ld_exmem),
    .in(ex_alu_out),
    .out(exmem_alu_out)
);

register rs2(
    .*,
    .load(ld_exmem),
    .in(ex_rs2),
    .out(exmem_rs2)
);

endmodule : exmem_reg