`define BAD_MUX_SEL $fatal("%0t %s %0d: Illegal mux select", $time, `__FILE__, `__LINE__)

import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module MEM (
    input ctrl_t            exmem_control,
    input rv32i_word        exmem_alu_out,
    input rv32i_word        mem_dcache_wdata,
    // dcache interface    
    input rv32i_word        dcache_rdata,
    output rv32i_word       dcache_wdata,
    output rv32i_word       dcache_addr,
    output logic            [3:0] dcache_byte_en,
    output logic            dcache_read,
    output logic            dcache_write,
    // output from dcache (for reads)
    output rv32i_word       mem_rdata
);

// assign dcache_wdata = mem_dcache_wdata;
assign dcache_addr = {exmem_alu_out[31:2], 2'b0};
assign dcache_write = exmem_control.dcache_write;
assign dcache_read = exmem_control.dcache_read;

always_comb begin : WRITE_MASK
    unique case(exmem_control.funct3)
        rv32i_types::sh: begin
            // mask correct half word
            unique case(exmem_alu_out[1])
                1'b0: dcache_byte_en = 4'b0011;
                1'b1: dcache_byte_en = 4'b1100;
                default: `BAD_MUX_SEL; 
            endcase
        end
        rv32i_types::sb: begin
            // mask correct byte
            unique case(exmem_alu_out[1:0])
                2'b00: dcache_byte_en = 4'b0001;
                2'b01: dcache_byte_en = 4'b0010;
                2'b10: dcache_byte_en = 4'b0100;
                2'b11: dcache_byte_en = 4'b1000;
                default: `BAD_MUX_SEL;
            endcase
        end    
        // mask entire word
        rv32i_types::sw:            dcache_byte_en = 4'hF;        
        // mask nothing
        default:                    dcache_byte_en = 4'h0;        
    endcase

    // @FWD
    unique case (exmem_control.funct3)
        rv32i_types::sb:        dcache_wdata = mem_dcache_wdata << (exmem_alu_out[1:0] * 8);
        rv32i_types::sh:        dcache_wdata = mem_dcache_wdata << (exmem_alu_out[1] * 16);
        default:                dcache_wdata = mem_dcache_wdata;
    endcase
end

always_comb begin : READ_DATA
    unique case (exmem_control.regfilemux_sel)
        regfilemux::lw:         mem_rdata = dcache_rdata;
        regfilemux::lb:
            begin
                unique case(exmem_alu_out[1:0])
                    2'd0:       mem_rdata = {{24{dcache_rdata[7]}}, dcache_rdata[7:0]};    // SEXT bottom byte
                    2'd1:       mem_rdata = {{24{dcache_rdata[15]}}, dcache_rdata[15:8]};  // SEXT second byte
                    2'd2:       mem_rdata = {{24{dcache_rdata[23]}}, dcache_rdata[23:16]}; // SEXT third byte
                    2'd3:       mem_rdata = {{24{dcache_rdata[31]}}, dcache_rdata[31:24]}; // SEXT top byte
                    default:    `BAD_MUX_SEL;
                endcase
            end
        regfilemux::lh:             
            begin
                unique case(exmem_alu_out[1])
                    1'b0:       mem_rdata = {{16{dcache_rdata[15]}}, dcache_rdata[15:0]};  // SEXT bottom half-word
                    1'b1:       mem_rdata = {{16{dcache_rdata[31]}}, dcache_rdata[31:16]}; // SEXT top half-word
                    default:    `BAD_MUX_SEL;
                endcase
            end
        regfilemux::lbu:
            begin
                unique case(exmem_alu_out[1:0])
                    2'd0:       mem_rdata = {24'd0, dcache_rdata[7:0]};
                    2'd1:       mem_rdata = {24'd0, dcache_rdata[15:8]};
                    2'd2:       mem_rdata = {24'd0, dcache_rdata[23:16]};
                    2'd3:       mem_rdata = {24'd0, dcache_rdata[31:24]};
                    default:    `BAD_MUX_SEL;
                endcase
            end
        regfilemux::lhu:            
            begin
                unique case(exmem_alu_out[1])
                    1'b0:       mem_rdata = {16'd0, dcache_rdata[15:0]};
                    1'b1:       mem_rdata = {16'd0, dcache_rdata[31:16]};
                    default:    `BAD_MUX_SEL;
                endcase
            end
        default:                mem_rdata = dcache_rdata;
    endcase
end

endmodule : MEM