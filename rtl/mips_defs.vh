// mips_defs.vh -- shared encodings for the mini-MIPS-16 core.
//
// Included by mips_control.v and mips_alu.v. The same encodings are used by
// the assembler / reference model in tools/mips_isa.py and documented in
// docs/ISA.md -- keep the three in sync.

`ifndef MIPS_DEFS_VH
`define MIPS_DEFS_VH

// ---------------------------------------------------------------------------
// Opcodes: instr[15:12]
// ---------------------------------------------------------------------------
`define MIPS_OP_RTYPE  4'h0   // rd = rs <funct> rt           (ALU, R format)
`define MIPS_OP_RSPEC  4'h1   // shifts by register, JR, JALR (R format)
`define MIPS_OP_ADDI   4'h2   // rt = rs + sext(imm6)
`define MIPS_OP_SLTI   4'h3   // rt = (rs < sext(imm6)) signed
`define MIPS_OP_ANDI   4'h4   // rt = rs & zext(imm6)
`define MIPS_OP_ORI    4'h5   // rt = rs | zext(imm6)
`define MIPS_OP_SHI    4'h6   // rt = rs <shift imm[5:4]> imm[3:0]
`define MIPS_OP_LUI    4'h7   // rd = {imm8, 8'h00}           (rd in [11:9])
`define MIPS_OP_LW     4'h8   // rt = M[rs + sext(imm6)]
`define MIPS_OP_SW     4'h9   // M[rs + sext(imm6)] = rt
`define MIPS_OP_BEQ    4'hA   // if (rs == rt) pc = pc + 1 + sext(imm6)
`define MIPS_OP_BNE    4'hB   // if (rs != rt) pc = pc + 1 + sext(imm6)
`define MIPS_OP_J      4'hC   // pc = target12
`define MIPS_OP_JAL    4'hD   // r7 = pc + 1; pc = target12
`define MIPS_OP_LLI    4'hE   // rd = {rd[15:8], imm8}       (rd in [11:9])
`define MIPS_OP_HALT   4'hF   // stop the core

// ---------------------------------------------------------------------------
// funct field instr[2:0] of MIPS_OP_RTYPE (also ALU control 0..7)
// ---------------------------------------------------------------------------
`define MIPS_FN_ADD    3'd0
`define MIPS_FN_SUB    3'd1
`define MIPS_FN_AND    3'd2
`define MIPS_FN_OR     3'd3
`define MIPS_FN_XOR    3'd4
`define MIPS_FN_NOR    3'd5
`define MIPS_FN_SLT    3'd6
`define MIPS_FN_SLTU   3'd7

// ---------------------------------------------------------------------------
// funct field instr[2:0] of MIPS_OP_RSPEC
//   funct[2] == 0 : shift rs by rt[3:0], type = funct[1:0]
// ---------------------------------------------------------------------------
`define MIPS_FN_SLLV   3'd0
`define MIPS_FN_SRLV   3'd1
`define MIPS_FN_SRAV   3'd2
`define MIPS_FN_RORV   3'd3
`define MIPS_FN_JR     3'd4
`define MIPS_FN_JALR   3'd5
//                     3'd6, 3'd7 : reserved, executed as NOP

// ---------------------------------------------------------------------------
// ALU control (4 bits). 0..7 equal the R-type funct codes; 8..11 are the
// shifts, {2'b10, shift type}.
// ---------------------------------------------------------------------------
`define MIPS_ALU_ADD   4'h0
`define MIPS_ALU_SUB   4'h1
`define MIPS_ALU_AND   4'h2
`define MIPS_ALU_OR    4'h3
`define MIPS_ALU_XOR   4'h4
`define MIPS_ALU_NOR   4'h5
`define MIPS_ALU_SLT   4'h6
`define MIPS_ALU_SLTU  4'h7
`define MIPS_ALU_SLL   4'h8
`define MIPS_ALU_SRL   4'h9
`define MIPS_ALU_SRA   4'hA
`define MIPS_ALU_ROR   4'hB
`define MIPS_ALU_PASSB 4'hC   // y = b               (LUI)
`define MIPS_ALU_LLI   4'hD   // y = {a[15:8], b[7:0]} (LLI)

`endif
