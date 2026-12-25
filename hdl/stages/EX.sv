`define BAD_MUX_SEL $fatal("%0t %s %0d: Illegal mux select", $time, `__FILE__, `__LINE__)

import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module EX (
    input   ctrl_t          idex_control,
    input   rv32i_word      idex_rs1,
    input   rv32i_word      ex_rs1_in,
    input   rv32i_word      ex_rs2_in,
    input   rv32i_word      idex_pc,

    output  logic           ex_br_en,
    output  rv32i_word      ex_alu_out
);

rv32i_word alu_a, alu_b;
rv32i_word cmp_a, cmp_b;

assign cmp_a = ex_rs1_in;

always_comb begin : MUXES
    
    // cmp input b mux
    unique case (idex_control.cmpmux_sel)
        cmpmux::rs2_out:        cmp_b = ex_rs2_in;
        cmpmux::i_imm:          cmp_b = idex_control.imm;
        default:                `BAD_MUX_SEL;
    endcase

    // alu mux 1
    unique case (idex_control.alumux1_sel)
        alumux::rs1_out:        alu_a = ex_rs1_in; 
        alumux::pc_out:         alu_a = idex_pc;
        default:                `BAD_MUX_SEL;
    endcase
    // alu mux 2
    unique case (idex_control.alumux2_sel)
        alumux::rs2_out:        alu_b = ex_rs2_in;
        alumux::i_imm, alumux::u_imm, alumux::b_imm, alumux::s_imm, alumux::j_imm:
                                alu_b = idex_control.imm;
        default:                `BAD_MUX_SEL;
    endcase
end

alu ALU(
    .aluop(idex_control.aluop),
    .a(alu_a),
    .b(alu_b),
    .f(ex_alu_out)
);

cmp CMP(
    .cmpop(idex_control.cmpop),
    .a(cmp_a),
    .b(cmp_b),
    .f(ex_br_en)
);

endmodule : EX