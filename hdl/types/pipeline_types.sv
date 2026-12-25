package pipeline_types;
    import rv32i_types::*;
    import pcmux::*;
    import marmux::*;
    import cmpmux::*;
    import alumux::*;
    import regfilemux::*;
    
    typedef struct packed {
        rv32i_opcode        opcode;
        logic               [4:0] rd;
        logic               [4:0] rs1;
        logic               [4:0] rs2;
        branch_funct3_t     branch_funct3;
        load_funct3_t       load_funct3;
        store_funct3_t      store_funct3;
        arith_funct3_t      arith_funct3;
        logic               [6:0] funct7; // srl/sra, add/sub, can make a type? 
        rv32i_word          i_imm;
        rv32i_word          s_imm;
        rv32i_word          b_imm;
        rv32i_word          u_imm;
        rv32i_word          j_imm;
    } instruction_t;

    typedef struct packed {
        // used in IF stage
        pcmux_sel_t         pcmux_sel;          // comes from EX/MEM
        logic               load_pc;            // comes from EX/MEM
        
        // used in ID stage
        rv32i_opcode        opcode;             // used in control rom to set signals
        logic               [2:0] funct3;      // used in contrl rom to set signals for execute
        logic               [6:0] funct7;      // used in contrl rom to set signals for execute
        
        // used in EX stage
        alumux1_sel_t       alumux1_sel;        
        alumux2_sel_t       alumux2_sel;
        rv32i_word          imm;                // comes from instruction in ID stage
        alu_ops             aluop;
        cmpmux_sel_t        cmpmux_sel;
        branch_funct3_t     cmpop;
        
        // used in MEM stage
        logic               dcache_read;
        logic               dcache_write;

        // used for regfile interaction
        logic               load_regfile;       // comes from MEM/WB
        regfilemux_sel_t    regfilemux_sel;     // comes from MEM/WB
        logic               [4:0] rd;           // comes from decode
        logic               [4:0] rs2;          // comes from decode
        logic               [4:0] rs1;          // comes from decode
    } ctrl_t;
endpackage