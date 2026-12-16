// mips_alu -- 16-bit ALU of the mini-MIPS-16 core (EX stage).
//
// Purely combinational. Shifts and rotates use b[3:0] as the amount, so the
// same unit serves SLLV/SRLV/SRAV/RORV (b = rt) and SLLI/SRLI/SRAI/RORI
// (b = zero-extended imm6, whose low 4 bits are the amount).

`include "mips_defs.vh"
`default_nettype none

module mips_alu (
    input  wire [3:0]  alu_ctl,
    input  wire [15:0] a,
    input  wire [15:0] b,
    output reg  [15:0] y
);

    wire [3:0]  shamt = b[3:0];
    wire        lt_s  = $signed(a) < $signed(b);
    wire        lt_u  = a < b;
    wire [31:0] rot   = {a, a} >> shamt;   // rotate right = low half

    always @* begin
        case (alu_ctl)
            `MIPS_ALU_ADD:   y = a + b;
            `MIPS_ALU_SUB:   y = a - b;
            `MIPS_ALU_AND:   y = a & b;
            `MIPS_ALU_OR:    y = a | b;
            `MIPS_ALU_XOR:   y = a ^ b;
            `MIPS_ALU_NOR:   y = ~(a | b);
            `MIPS_ALU_SLT:   y = {15'd0, lt_s};
            `MIPS_ALU_SLTU:  y = {15'd0, lt_u};
            `MIPS_ALU_SLL:   y = a << shamt;
            `MIPS_ALU_SRL:   y = a >> shamt;
            `MIPS_ALU_SRA:   y = $signed(a) >>> shamt;
            `MIPS_ALU_ROR:   y = rot[15:0];
            `MIPS_ALU_PASSB: y = b;
            `MIPS_ALU_LLI:   y = {a[15:8], b[7:0]};
            default:         y = 16'h0000;
        endcase
    end

endmodule

`default_nettype wire
