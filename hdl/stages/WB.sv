import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module WB (
    input ctrl_t            memwb_control,
    // inputs to regfilemux
    input rv32i_word        memwb_alu_out,
    input logic             memwb_br_en,
    input rv32i_word        memwb_rdata,
    input rv32i_word        memwb_pc,
    // data written to registers
    output rv32i_word       wb_data
);

always_comb begin : WRITEBACK
    unique case (memwb_control.regfilemux_sel)
        regfilemux::alu_out:                wb_data = memwb_alu_out;
        regfilemux::br_en:                  wb_data = {31'b0, memwb_br_en};
        regfilemux::u_imm:                  wb_data = memwb_control.imm;
        regfilemux::pc_plus4:               wb_data = memwb_pc + 4;
        regfilemux::lw, regfilemux::lb, regfilemux::lbu, regfilemux::lh, regfilemux::lhu:   
                                            wb_data = memwb_rdata;
    endcase
end

endmodule : WB