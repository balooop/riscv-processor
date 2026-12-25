`define CMP_ERR $fatal("%0t %s %0d: Comparator", $time, `__FILE__, `__LINE__)

import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module cmp
(
    input branch_funct3_t cmpop,
    input rv32i_word a, b,
    output logic f
);

always_comb
begin
    unique case (cmpop)
        beq:     f = (a !== b) ? 1'b0 : 1'b1;
        bne:     f = (a === b) ? 1'b0 : 1'b1;
        blt:     f = ($signed(a) >= $signed(b)) ? 1'b0 : 1'b1;
        bge:     f = ($signed(a) < $signed(b)) ? 1'b0 : 1'b1;
        bltu:    f = (a >= b) ? 1'b0 : 1'b1;
        bgeu:    f = (a < b) ? 1'b0 : 1'b1;
    endcase
end

endmodule : cmp
