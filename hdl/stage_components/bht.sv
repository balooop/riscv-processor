import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import rv32i_types::*;

module branch_history_table (
    input logic         clk,
    input logic         rst,

    input logic         ld_bht,
    input rv32i_word    if_pc,
    input rv32i_word    if_instruction,
    input rv32i_word    exmem_pc,
    input rv32i_opcode  exmem_opcode,
    input rv32i_word    icache_rdata,

    input logic         branch_misprediction,
    output logic        bht_prediction,
    output rv32i_word   bht_predicted_pc,

    output  int         bht_total_predictions_counter,
    output  int         bht_misprediction_counter,
    output  int         bht_correct_prediction_counter
);

// enum logic [1:0] {WT, ST, WNT, SNT} next_state, cur_state, bht [511:0];
parameter bht_size = 32'd512;
parameter bht_bits = 32'd9;

enum logic [1:0] {WT, ST, WNT, SNT} next_state, cur_state, bht [bht_size-1:0];

logic           [bht_bits-1:0] if_pc_idx, exmem_pc_idx;
// logic           [8:0] if_pc_idx, exmem_pc_idx;
logic           exmem_branch;
rv32i_word      if_b_imm;

// assign if_pc_idx = if_pc[9:2];
// assign exmem_pc_idx = exmem_pc[9:2];
assign if_pc_idx = if_pc[bht_bits-1:0];
assign exmem_pc_idx = exmem_pc[bht_bits-1:0];

assign if_b_imm = {{20{if_instruction[31]}}, if_instruction[7], if_instruction[30:25], if_instruction[11:8], 1'b0};
assign cur_state = bht[exmem_pc_idx];

// predictor
always_comb begin : bht_predictor
    case (bht[if_pc_idx])
        WT, ST: begin
            bht_predicted_pc = if_pc + if_b_imm;
        end 
        WNT, SNT: begin
            bht_predicted_pc = if_pc + 4;
        end 
        default: begin
            bht_predicted_pc = if_pc + 4;
        end 
    endcase
end

// 2-bit predictor state machine
always_comb begin : bht_update_logic
    exmem_branch = (exmem_opcode == rv32i_types::op_br) ? 1'b1 : 1'b0; 
    bht_prediction = (rv32i_opcode'(icache_rdata[6:0]) == rv32i_types::op_br); 
    if (exmem_branch)  begin
        case (bht[exmem_pc_idx])
            ST:
                if(branch_misprediction)                next_state = WT;
                else                                    next_state = ST;
            WT:
                if(branch_misprediction)                next_state = WNT;
                else                                    next_state = ST;
            WNT:
                if(branch_misprediction)                next_state = WT;
                else                                    next_state = SNT;
            SNT:
                if(branch_misprediction)                next_state = WNT;
                else                                    next_state = SNT;
            default:                                    next_state = bht[exmem_pc_idx];    
        endcase
    end
    else                                                next_state = bht[exmem_pc_idx];
end
always_ff @(posedge clk) begin : bht_update
    if (rst)    
        for (int i = 0; i < 512; ++i)       bht[i] <= ST;
    bht[exmem_pc_idx] <= next_state;
end 

// Performance counter
always_ff @(posedge clk) begin : bht_berformance_bounter
    if (rst) begin
        bht_misprediction_counter <= 0;
        bht_correct_prediction_counter <= 0;
        bht_total_predictions_counter <= 0;
    end
	else if (ld_bht) begin
        if (exmem_opcode == op_br)begin
            case (branch_misprediction)
                1'b0: begin
                    bht_correct_prediction_counter <= bht_correct_prediction_counter + 1;
                    bht_total_predictions_counter <= bht_total_predictions_counter + 1;
                end
                1'b1: begin
                    bht_misprediction_counter <= bht_misprediction_counter + 1;
                    bht_total_predictions_counter <= bht_total_predictions_counter + 1;
                end
            endcase
        end
    end

    
end
endmodule : branch_history_table
