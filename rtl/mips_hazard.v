// mips_hazard -- data-hazard unit of the mini-MIPS-16 pipeline.
//
// Forwarding (EX stage operands):
//   fwd = 2'b10 : take the EX/MEM result (instruction one ahead)
//   fwd = 2'b01 : take the MEM/WB result (instruction two ahead)
//   fwd = 2'b00 : take the value read from the register file in ID
// The youngest producer wins. r0 is never forwarded.
// A value three instructions ahead is covered by the register-file
// write-through bypass (mips_regfile).
//
// Load-use stall (ID stage):
//   a LW in EX whose destination is read by the instruction in ID. The
//   loaded word only exists at the end of MEM, so the ID instruction waits
//   one cycle (PC and IF/ID hold, a bubble goes into ID/EX) and then gets it
//   through the MEM/WB forwarding path.

`default_nettype none

module mips_hazard (
    // instruction in ID
    input  wire [2:0] id_rs,
    input  wire [2:0] id_rt,
    input  wire       id_uses_rs,
    input  wire       id_uses_rt,
    // instruction in EX (ID/EX register)
    input  wire [2:0] ex_rs,
    input  wire [2:0] ex_rt,
    input  wire       ex_mem_read,
    input  wire [2:0] ex_dst,
    // instruction in MEM (EX/MEM register)
    input  wire       mem_reg_write,
    input  wire [2:0] mem_dst,
    // instruction in WB (MEM/WB register)
    input  wire       wb_reg_write,
    input  wire [2:0] wb_dst,

    output wire       stall,
    output wire [1:0] fwd_a,
    output wire [1:0] fwd_b
);

    // ---------------- load-use stall ----------------
    assign stall = ex_mem_read && (ex_dst != 3'd0) &&
                   ((id_uses_rs && (id_rs == ex_dst)) ||
                    (id_uses_rt && (id_rt == ex_dst)));

    // ---------------- forwarding ----------------
    wire mem_live = mem_reg_write && (mem_dst != 3'd0);
    wire wb_live  = wb_reg_write  && (wb_dst  != 3'd0);

    assign fwd_a = (mem_live && (mem_dst == ex_rs)) ? 2'b10 :
                   (wb_live  && (wb_dst  == ex_rs)) ? 2'b01 : 2'b00;

    assign fwd_b = (mem_live && (mem_dst == ex_rt)) ? 2'b10 :
                   (wb_live  && (wb_dst  == ex_rt)) ? 2'b01 : 2'b00;

endmodule

`default_nettype wire
