// mips_control -- instruction decoder of the mini-MIPS-16 core (ID stage).
//
// Instruction formats (16 bits):
//   R : op[15:12] rs[11:9] rt[8:6] rd[5:3] funct[2:0]
//   I : op[15:12] rs[11:9] rt[8:6] imm6[5:0]
//   U : op[15:12] rd[11:9] -[8]    imm8[7:0]          (LUI, LLI)
//   J : op[15:12] target12[11:0]                       (J, JAL)
//
// The decoder also says which source registers an instruction really reads
// (uses_rs / uses_rt): the hazard unit only stalls on those, so an
// instruction never waits for a register it does not need.
// 16'h0000 (add r0, r0, r0) is the NOP.

`include "mips_defs.vh"
`default_nettype none

module mips_control (
    input  wire [15:0] instr,

    output reg         reg_write,  // write dst in WB
    output reg  [2:0]  dst,        // destination register
    output reg         uses_rs,    // reads register instr[11:9]
    output reg         uses_rt,    // reads register instr[8:6]
    output reg  [3:0]  alu_ctl,    // ALU operation
    output reg         alu_src,    // 1: ALU B operand = imm, 0: rt
    output reg  [15:0] imm,        // immediate / jump target
    output reg         mem_read,   // LW
    output reg         mem_write,  // SW
    output reg         br_eq,      // BEQ
    output reg         br_ne,      // BNE
    output reg         jump,       // J, JAL     (target = imm)
    output reg         jump_reg,   // JR, JALR   (target = rs)
    output reg         link,       // JAL, JALR  (result = pc + 1)
    output reg         halt        // HALT
);

    wire [3:0] op    = instr[15:12];
    wire [2:0] rs    = instr[11:9];
    wire [2:0] rt    = instr[8:6];
    wire [2:0] rd    = instr[5:3];
    wire [2:0] funct = instr[2:0];

    wire [15:0] sext6 = {{10{instr[5]}}, instr[5:0]};
    wire [15:0] zext6 = {10'd0, instr[5:0]};

    always @* begin
        // defaults: an instruction that does nothing
        reg_write = 1'b0;
        dst       = 3'd0;
        uses_rs   = 1'b0;
        uses_rt   = 1'b0;
        alu_ctl   = `MIPS_ALU_ADD;
        alu_src   = 1'b0;
        imm       = sext6;
        mem_read  = 1'b0;
        mem_write = 1'b0;
        br_eq     = 1'b0;
        br_ne     = 1'b0;
        jump      = 1'b0;
        jump_reg  = 1'b0;
        link      = 1'b0;
        halt      = 1'b0;

        case (op)
            `MIPS_OP_RTYPE: begin
                reg_write = 1'b1;
                dst       = rd;
                uses_rs   = 1'b1;
                uses_rt   = 1'b1;
                alu_ctl   = {1'b0, funct};
            end

            `MIPS_OP_RSPEC: begin
                case (funct)
                    `MIPS_FN_SLLV, `MIPS_FN_SRLV, `MIPS_FN_SRAV, `MIPS_FN_RORV: begin
                        reg_write = 1'b1;
                        dst       = rd;
                        uses_rs   = 1'b1;
                        uses_rt   = 1'b1;
                        alu_ctl   = {2'b10, funct[1:0]};
                    end
                    `MIPS_FN_JR: begin
                        uses_rs   = 1'b1;
                        jump_reg  = 1'b1;
                    end
                    `MIPS_FN_JALR: begin
                        reg_write = 1'b1;
                        dst       = rd;
                        uses_rs   = 1'b1;
                        jump_reg  = 1'b1;
                        link      = 1'b1;
                    end
                    default: ;   // reserved: NOP
                endcase
            end

            `MIPS_OP_ADDI: begin
                reg_write = 1'b1;
                dst       = rt;
                uses_rs   = 1'b1;
                alu_src   = 1'b1;
                imm       = sext6;
                alu_ctl   = `MIPS_ALU_ADD;
            end

            `MIPS_OP_SLTI: begin
                reg_write = 1'b1;
                dst       = rt;
                uses_rs   = 1'b1;
                alu_src   = 1'b1;
                imm       = sext6;
                alu_ctl   = `MIPS_ALU_SLT;
            end

            `MIPS_OP_ANDI: begin
                reg_write = 1'b1;
                dst       = rt;
                uses_rs   = 1'b1;
                alu_src   = 1'b1;
                imm       = zext6;
                alu_ctl   = `MIPS_ALU_AND;
            end

            `MIPS_OP_ORI: begin
                reg_write = 1'b1;
                dst       = rt;
                uses_rs   = 1'b1;
                alu_src   = 1'b1;
                imm       = zext6;
                alu_ctl   = `MIPS_ALU_OR;
            end

            `MIPS_OP_SHI: begin
                reg_write = 1'b1;
                dst       = rt;
                uses_rs   = 1'b1;
                alu_src   = 1'b1;
                imm       = zext6;                    // amount = imm[3:0]
                alu_ctl   = {2'b10, instr[5:4]};      // shift type = imm[5:4]
            end

            `MIPS_OP_LUI: begin
                reg_write = 1'b1;
                dst       = rs;                       // U format: rd in [11:9]
                alu_src   = 1'b1;
                imm       = {instr[7:0], 8'h00};
                alu_ctl   = `MIPS_ALU_PASSB;
            end

            `MIPS_OP_LLI: begin
                reg_write = 1'b1;
                dst       = rs;                       // U format: rd in [11:9]
                uses_rs   = 1'b1;                     // keeps rd[15:8]
                alu_src   = 1'b1;
                imm       = {8'h00, instr[7:0]};
                alu_ctl   = `MIPS_ALU_LLI;
            end

            `MIPS_OP_LW: begin
                reg_write = 1'b1;
                dst       = rt;
                uses_rs   = 1'b1;
                alu_src   = 1'b1;
                imm       = sext6;
                mem_read  = 1'b1;
            end

            `MIPS_OP_SW: begin
                uses_rs   = 1'b1;
                uses_rt   = 1'b1;
                alu_src   = 1'b1;
                imm       = sext6;
                mem_write = 1'b1;
            end

            `MIPS_OP_BEQ: begin
                uses_rs   = 1'b1;
                uses_rt   = 1'b1;
                imm       = sext6;
                br_eq     = 1'b1;
            end

            `MIPS_OP_BNE: begin
                uses_rs   = 1'b1;
                uses_rt   = 1'b1;
                imm       = sext6;
                br_ne     = 1'b1;
            end

            `MIPS_OP_J: begin
                imm       = {4'd0, instr[11:0]};
                jump      = 1'b1;
            end

            `MIPS_OP_JAL: begin
                reg_write = 1'b1;
                dst       = 3'd7;                     // r7 = return address
                imm       = {4'd0, instr[11:0]};
                jump      = 1'b1;
                link      = 1'b1;
            end

            `MIPS_OP_HALT: begin
                halt      = 1'b1;
            end

            default: ;
        endcase
    end

endmodule

`default_nettype wire
