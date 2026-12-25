import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module ID (
    input   logic               clk,
    input   logic               rst,
    input   rv32i_word          ifid_instruction,
    output  ctrl_t              id_control           
);

// creates control word for current instructioon
control control_rom(
    .instruction(ifid_instruction),
    .control_word(id_control)
);

endmodule : ID