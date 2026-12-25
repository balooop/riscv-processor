import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module memwb_reg (
    input   logic           clk,
    input   logic           rst,
    input   logic           ld_memwb,
    // store instruction and control word
    input   ctrl_t          exmem_control,
    output  ctrl_t          memwb_control,
    // store EX stage outputs for writeback
    input   logic           exmem_br_en,
    input   rv32i_word      exmem_alu_out,
    output  logic           memwb_br_en,
    output  rv32i_word      memwb_alu_out,
    // store dcache output
    input   rv32i_word      mem_rdata,
    output  rv32i_word      memwb_rdata,
    // store PC value
    input   rv32i_word      exmem_pc,
    output  rv32i_word      memwb_pc
);

register _PC(
    .*,
    .load(ld_memwb),
    .in(exmem_pc),
    .out(memwb_pc)
);

register #(.width($bits(ctrl_t))) control(
    .*,
    .load(ld_memwb),
    .in(exmem_control),
    .out(memwb_control)
);

register #(.width(1)) br_en(
    .*,
    .load(ld_memwb),
    .in(exmem_br_en),
    .out(memwb_br_en)
);

register alu_out(
    .*,
    .load(ld_memwb),
    .in(exmem_alu_out),
    .out(memwb_alu_out)
);

register rdata(
    .*,
    .load(ld_memwb),
    .in(mem_rdata),
    .out(memwb_rdata)
);

endmodule : memwb_reg