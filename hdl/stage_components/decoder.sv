import rv32i_types::*;
import pcmux::*;
import marmux::*;
import cmpmux::*;
import alumux::*;
import regfilemux::*;
import pipeline_types::*;

module control(
    input   rv32i_word      instruction,
    output  ctrl_t          control_word
);

pcmux_sel_t         pcmux_sel;       
logic               load_pc;       
rv32i_opcode        opcode;          
logic               [2:0] funct3;   
logic               [6:0] funct7;   
alumux1_sel_t       alumux1_sel;
alumux2_sel_t       alumux2_sel;
rv32i_word          imm;        
rv32i_word          i_imm;        
rv32i_word          u_imm;        
rv32i_word          b_imm;        
rv32i_word          s_imm;        
rv32i_word          j_imm;        
alu_ops             aluop;
cmpmux_sel_t        cmpmux_sel;
branch_funct3_t     cmpop;
logic               dcache_read;
logic               dcache_write;
logic               load_regfile;       
regfilemux_sel_t    regfilemux_sel;     
logic               [4:0] rd;          
logic               [4:0] rs2;          
logic               [4:0] rs1;  

// putting local variables in the struct
assign control_word.funct3 = funct3;
assign control_word.funct7 = funct7;
assign control_word.opcode = opcode;
assign control_word.rd = rd;
assign control_word.rs1 = rs1;
assign control_word.rs2 = rs2;

assign control_word.load_pc = load_pc;
assign control_word.alumux1_sel = alumux1_sel;
assign control_word.alumux2_sel = alumux2_sel;
assign control_word.imm = imm;
assign control_word.aluop = aluop;
assign control_word.cmpmux_sel = cmpmux_sel;
assign control_word.cmpop = cmpop;
assign control_word.dcache_read = dcache_read;
assign control_word.dcache_write = dcache_write;
assign control_word.load_regfile = load_regfile;
assign control_word.regfilemux_sel = regfilemux_sel;

// get parts of instruction
assign funct3 = instruction[14:12];
assign funct7 = instruction[31:25];
assign opcode = rv32i_opcode'(instruction[6:0]);
assign rd = instruction[11:7];
assign rs1 = instruction[19:15];
assign rs2 = instruction[24:20];

assign i_imm = {{21{instruction[31]}}, instruction[30:20]};
assign u_imm = {instruction[31:12], 12'h000};
assign b_imm = {{20{instruction[31]}}, instruction[7], instruction[30:25], instruction[11:8], 1'b0};
assign s_imm = {{21{instruction[31]}}, instruction[30:25], instruction[11:7]};
assign j_imm = {{12{instruction[31]}}, instruction[19:12], instruction[20], instruction[30:21], 1'b0};

/*****************************************************************************/
/* Functions from MP2 for settting alu, cmp, pc and regfile signals */
function void loadPC(pcmux::pcmux_sel_t sel = pcmux::pc_plus4);
    load_pc = 1'b1;
    pcmux_sel = sel;
endfunction

function void loadRegfile(regfilemux::regfilemux_sel_t sel = regfilemux::alu_out);
    load_regfile = 1'b1;
    regfilemux_sel = sel;
endfunction

function void setALU(   alumux::alumux1_sel_t sel1 = alumux::rs1_out,
                        alumux::alumux2_sel_t sel2 = alumux::i_imm,
                        logic setop = 1'b0, 
                        alu_ops op = alu_add);
    /* Student code here */
    alumux1_sel = sel1;
    alumux2_sel = sel2;
    if (setop)
        aluop = op; // else default value
endfunction

function automatic void setCMP( cmpmux::cmpmux_sel_t sel = cmpmux::rs2_out, 
                                branch_funct3_t op = beq);
    cmpmux_sel = sel;
    cmpop = op;
endfunction

/*****************************************************************************/
always_comb begin : SET_CTRL_SIGNALS
    // set_defaults();
    // set default load values
    load_pc = 1'b0;
    load_regfile = 1'b0;

    // set default mux selects
    pcmux_sel = pcmux::pc_plus4;
    alumux1_sel = alumux::rs1_out;
    alumux2_sel = alumux::i_imm;
    cmpmux_sel = cmpmux::rs2_out;
    regfilemux_sel = regfilemux::alu_out;
    
    // set default aluop and cmpop
    aluop = alu_add;
    cmpop = beq;

    // set default imm
    imm = i_imm;

    // set default dcache signals
    dcache_read = 1'b0;
    dcache_write = 1'b0;

    case(opcode)
        // u-type
        op_lui:
            begin
                loadPC(pcmux::pc_plus4);
                loadRegfile(regfilemux::u_imm);
                imm = u_imm;
            end
        op_auipc:
            begin
                setALU(alumux::pc_out, alumux::u_imm, 1'b1, alu_add);
                loadRegfile(regfilemux::alu_out);
                load_pc = 1'b1;
                imm = u_imm;
            end

        // j-type
        op_jal:
            begin
                loadPC(pcmux::alu_out);
                loadRegfile(regfilemux::pc_plus4);
                setALU(alumux::pc_out, alumux::j_imm);
                imm = j_imm;
            end

        // b-type
        op_br:
            begin
                loadPC(pcmux::pc_plus4);// @TODO why is this br_en? @CHANGED
                setALU(alumux::pc_out, alumux::b_imm, 1'b1, alu_add);
                cmpop = branch_funct3_t'(funct3);
                imm = b_imm;
            end

        // s-type
        op_store:
            begin
                alumux2_sel = alumux::s_imm;
                dcache_write = 1'b1;
                loadPC(pcmux::pc_plus4);
                imm = s_imm;
            end

        // r-type
        op_reg:
            begin
                imm = 32'b0;
                unique case(arith_funct3_t'(funct3))
                    add:
                        begin
                            loadPC(pcmux::pc_plus4);
                            unique case(funct7[5])                      // bit 5 of funct 7 is the only difference between alu add and suub
                                1'b0:       setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_add);
                                1'b1:       setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_sub);
                            endcase
                            loadRegfile(regfilemux::alu_out);           // store alu output in RD
                        end
                    aor:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_or);
                            loadRegfile(regfilemux::alu_out);
                        end
                    aand:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_and);
                            loadRegfile(regfilemux::alu_out);
                        end
                    axor:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_xor);
                            loadRegfile(regfilemux::alu_out);
                        end
                    sll:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_sll);
                            loadRegfile(regfilemux::alu_out); 
                        end
                    slt:
                        begin    
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::rs2_out);
                            setCMP(cmpmux::rs2_out, blt);
                            loadRegfile(regfilemux::br_en);
                        end
                    sltu:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::rs2_out);
                            setCMP(cmpmux::rs2_out, bltu);                  // set to bltu because we want unsigned shift
                            loadRegfile(regfilemux::br_en);
                        end
                    sr:
                        begin
                            loadPC(pcmux::pc_plus4);
                            unique case(funct7[5])                      // bit 5 of funct 7 is the only difference between alu add and suub
                                1'b0:       setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_srl);
                                1'b1:       setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_sra);
                            endcase
                            loadRegfile(regfilemux::alu_out);
                        end
                    default:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::rs2_out, 1'b1, alu_ops'(funct3));
                            loadRegfile(regfilemux::alu_out);
                        end
                endcase
            end
        
        // i-type
        op_jalr:
            begin
                loadPC(pcmux::alu_out);
                loadRegfile(regfilemux::pc_plus4);
                imm = i_imm;
            end
        op_load:
            begin
                setALU(alumux::rs1_out, alumux::i_imm, 1'b1, alu_add);
                imm = i_imm;
                dcache_read = 1'b1;
                loadPC(pcmux::pc_plus4);
                case (load_funct3_t'(funct3))
                    rv32i_types::lb:         loadRegfile(regfilemux::lb);    //000
                    rv32i_types::lh:         loadRegfile(regfilemux::lh);    //001
                    rv32i_types::lw:         loadRegfile(regfilemux::lw);    //010
                    rv32i_types::lbu:        loadRegfile(regfilemux::lbu);   //100
                    rv32i_types::lhu:        loadRegfile(regfilemux::lhu);   //101

                    default: ;
                endcase
            end
        op_imm:
            begin
                imm = i_imm;
                unique case(arith_funct3_t'(funct3))
                    slt:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setCMP(cmpmux::i_imm, blt);
                            loadRegfile(regfilemux::br_en);
                        end
                    sltu:
                        begin
                            loadPC();
                            setCMP(cmpmux::i_imm, bltu);
                            loadRegfile(regfilemux::br_en);
                        end
                    sr:
                        begin
                            loadPC();
                            if(funct7[5])       setALU(alumux::rs1_out, alumux::i_imm, 1'b1, alu_sra);
                            else                setALU(alumux::rs1_out, alumux::i_imm, 1'b1, alu_srl);
                            loadRegfile(regfilemux::alu_out);
                        end
                    add, sll, axor, aor, aand:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::i_imm, 1'b1, alu_ops'(funct3));
                            loadRegfile(regfilemux::alu_out);
                        end
                    default:
                        begin
                            loadPC(pcmux::pc_plus4);
                            setALU(alumux::rs1_out, alumux::i_imm, 1'b1, alu_ops'(funct3));
                            loadRegfile(regfilemux::alu_out);
                        end
                endcase
            end 
        default: ;
    endcase
end
assign control_word.pcmux_sel = pcmux_sel;
endmodule : control

