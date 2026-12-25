import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module datapath (
    input clk, 
    input rst, 

    // icache interface
    output  logic           icache_read,
    output  rv32i_word      icache_addr,
    input   logic           icache_resp, 
    input   rv32i_word      icache_rdata,

    // dcache interface
    output  logic           dcache_read,
    output  logic           dcache_write,
    output  logic           [3:0] dcache_byte_en,
    output  rv32i_word      dcache_addr,
    output  rv32i_word      dcache_wdata,
    input   logic           dcache_resp,
    input   rv32i_word      dcache_rdata,

    output  int             bht_total_predictions_counter,
    output  int             bht_correct_prediction_counter,
    output  int             bht_misprediction_counter
);

/*****************************************************************************/
/* Local Variables */
// instructions passed down pipeline
rv32i_word          if_instruction, ifid_instruction;
// control word passed down pipeline
ctrl_t              id_control, idex_control, exmem_control, memwb_control;
// pc value passed down pipeline from if stage
rv32i_word          if_pc, ifid_pc, idex_pc, exmem_pc, memwb_pc;
// load and reset signals for pipeline registers, stalls
logic               ld_ifid, ld_idex, ld_exmem, ld_memwb, ld_pc;
logic               rst_pc, rst_ifid, rst_idex, rst_exmem, rst_memwb;
logic               cache_stall, forward_stall;
// rs1 and rs2 data from regfile, passed down pipeline
rv32i_word          rs1_out, rs2_out, idex_rs1, idex_rs2, exmem_rs2, ex_rs1_in, ex_rs2_in;  // last 2 from forwarding unit
// alu out from ex stage, passed down pipeline
rv32i_word          ex_alu_out, exmem_alu_out, memwb_alu_out;
// br_en from ex stage, passed down pipeline
logic               ex_br_en, exmem_br_en, memwb_br_en;
// dcache_rdata from mem stage
rv32i_word          mem_rdata, memwb_rdata;
rv32i_word          mem_dcache_wdata;   // forwarded wdata signal
// data for writeback
rv32i_word          wb_data;
// bht signals
logic               bht_prediction, bht_br_en, branch_misprediction, ld_bht, jal_present;
logic               [31:0] bht_predicted_pc;
assign              ld_bht = ~cache_stall;

/*****************************************************************************/
always_comb begin : branch_pred
    jal_present = exmem_control.opcode == op_jalr || exmem_control.opcode == op_jal;
    bht_br_en = (exmem_br_en & exmem_control.opcode == op_br);
    if (exmem_control.opcode == op_br) begin
        case (bht_br_en)
            0: branch_misprediction = (idex_pc != (exmem_pc + 4));
            1: branch_misprediction = (idex_pc != {exmem_alu_out[31:2], 2'b0});
        endcase
    end
    else branch_misprediction = 1'b0;
end
// IF stage - PC and PCMux, interfaces with icache
IF IF(
    .*,
    .ld_pc(ld_pc),
    .rst(rst_pc),               // @FWD

    .exmem_br_en(exmem_br_en),
    .exmem_control(exmem_control),
    .exmem_alu_out(exmem_alu_out),
    
    
    .icache_rdata(icache_rdata),
    .icache_read(icache_read),
    .icache_addr(icache_addr),
    
    .if_instruction(if_instruction),
    .if_pc(if_pc),
    
    .bht_br_en(bht_br_en), 
    .bht_predicted_pc(bht_predicted_pc), 
    .branch_misprediction(branch_misprediction), 
    .bht_prediction(bht_prediction),
    .jal_present(jal_present),
    
    // .ex_alu_out(ex_alu_out),
    .exmem_pc(exmem_pc), 
    .idex_control(idex_control)
);

// IFID reg - holds PC and instruction (as bits, not processed)
ifid_reg IF_ID(
    // @TODO pass in PC
    .*,
    .ld_ifid(ld_ifid),      // @FWD
    .rst(rst_ifid),         // @FWD
    .if_pc(if_pc),
    .ifid_pc(ifid_pc),
    .if_instruction(if_instruction),
    .ifid_instruction(ifid_instruction)
);

// ID stage - processes instruction, creates control word and parsed instructin
ID ID(
    .*,
    .ifid_instruction(ifid_instruction),
    .id_control(id_control)
);

// Registers - input comes from WB stage (DR and in), source reg data comes from ID stage
regfile regfile(
    .*,
    .load(memwb_control.load_regfile),
    .in(wb_data),
    .src_a(id_control.rs1), 
    .src_b(id_control.rs2), 
    .dest(memwb_control.rd),
    .reg_a(rs1_out), 
    .reg_b(rs2_out)
);

// IDEX - stores instruction, control word, source reg outputs, and PC
idex_reg ID_EX(
    .*,
    .ld_idex(ld_idex),              // @FWD
    .rst(rst_idex),                 // @FWD
    .id_control(id_control),
    .idex_control(idex_control),
    .rs1_out(rs1_out),
    .rs2_out(rs2_out),
    .idex_rs1(idex_rs1),
    .idex_rs2(idex_rs2),
    .ifid_pc(ifid_pc),
    .idex_pc(idex_pc)
);

// EX stage - has an ALU and CMP (with muxes), performs operation
EX EX(
    .*,
    .idex_control(idex_control),
    .idex_rs1(idex_rs1),
    .ex_rs1_in(ex_rs1_in),
    .ex_rs2_in(ex_rs2_in),
    .idex_pc(idex_pc),
    .ex_br_en(ex_br_en),
    .ex_alu_out(ex_alu_out)
);

// EXMEM register - stores instruction, control word, rs2 output, alu/br output from EX, and PC
exmem_reg EX_MEM(
    .*,
    .ld_exmem(ld_exmem),        // @FWD
    .rst(rst_exmem),            // @FWD
    .idex_control(idex_control),
    .exmem_control(exmem_control),
    .ex_rs2(ex_rs2_in),
    .exmem_rs2(exmem_rs2),
    .ex_br_en(ex_br_en),
    .exmem_br_en(exmem_br_en),
    .ex_alu_out(ex_alu_out),
    .exmem_alu_out(exmem_alu_out),
    .idex_pc(idex_pc),
    .exmem_pc(exmem_pc)
);

// MEM stage - interacts with dcache, processes READ data (for loads)
MEM MEM(
    .exmem_control(exmem_control),
    .exmem_alu_out(exmem_alu_out),
    .mem_dcache_wdata(mem_dcache_wdata),    // @FWD
    .dcache_rdata(dcache_rdata),
    .dcache_wdata(dcache_wdata),
    .dcache_addr(dcache_addr),
    .dcache_byte_en(dcache_byte_en),
    .dcache_read(dcache_read),
    .dcache_write(dcache_write),
    .mem_rdata(mem_rdata)
);

// MEMWB register - stores various possible values to be written to registers
memwb_reg MEM_WB(
    .*, 
    .ld_memwb(ld_memwb),                // @FWD
    .rst(rst_memwb),                    // @FWD
    .exmem_control(exmem_control),
    .memwb_control(memwb_control),
    .exmem_br_en(exmem_br_en),
    .exmem_alu_out(exmem_alu_out),
    .memwb_br_en(memwb_br_en),
    .memwb_alu_out(memwb_alu_out),
    .mem_rdata(mem_rdata),
    .memwb_rdata(memwb_rdata),
    .exmem_pc(exmem_pc),
    .memwb_pc(memwb_pc)
);

// WB stage - implements regfile mux to write back to registers
WB WB(
    .memwb_control(memwb_control),
    .memwb_alu_out(memwb_alu_out),
    .memwb_br_en(memwb_br_en),
    .memwb_rdata(memwb_rdata),
    .memwb_pc(memwb_pc),
    .wb_data(wb_data)
);

forwarding_unit FWD(
    .*,
    .idex_control(idex_control),
    .exmem_control(exmem_control),
    .memwb_control(memwb_control),
    .mem_rdata(mem_rdata),

    .exmem_alu_out(((((((((((((exmem_alu_out))))))))))))),
    .exmem_rs2(exmem_rs2),
    .idex_rs1(idex_rs1),
    .idex_rs2(idex_rs2),

    .exmem_br_en(exmem_br_en),
    .wb_data(wb_data),
    .ex_rs1_in(ex_rs1_in),
    .ex_rs2_in(ex_rs2_in),

    .mem_dcache_wdata(mem_dcache_wdata),

    .icache_read(icache_read),
    .icache_resp(icache_resp),

    .dcache_read(dcache_read),
    .dcache_write(dcache_write),
    .dcache_resp(dcache_resp),

    .branch_misprediction(branch_misprediction),
    .jal_present(jal_present),

    .cache_stall(cache_stall),
    .forward_stall(forward_stall),

    .ld_pc(ld_pc),
    .ld_ifid(ld_ifid),
    .ld_idex(ld_idex),
    .ld_exmem(ld_exmem),
    .ld_memwb(ld_memwb),

    .rst_pc(rst_pc),
    .rst_ifid(rst_ifid),
    .rst_idex(rst_idex),
    .rst_exmem(rst_exmem),
    .rst_memwb(rst_memwb)
);

branch_history_table bht(
    .*,
    .ld_bht(ld_bht),
    .if_pc(if_pc),
    .icache_rdata(icache_rdata),
    .if_instruction(if_instruction),
    .exmem_pc(exmem_pc),
    .exmem_opcode(exmem_control.opcode),
    .bht_prediction(bht_prediction),
    .bht_predicted_pc(bht_predicted_pc),
    .branch_misprediction(branch_misprediction),
    // performance counters
    .bht_total_predictions_counter(bht_total_predictions_counter),
    .bht_correct_prediction_counter(bht_correct_prediction_counter),
    .bht_misprediction_counter(bht_misprediction_counter)
);

endmodule : datapath