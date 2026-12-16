// mips_core -- 5-stage pipelined mini-MIPS-16 core.
//
//   IF  : PC -> instruction memory (combinational read)
//   ID  : decode, register read (with WB write-through), load-use stall
//   EX  : forwarding muxes, ALU, branch compare, jump/branch target
//   MEM : data memory / memory-mapped I/O access
//   WB  : register write
//
// Control transfers (BEQ/BNE taken, J, JAL, JR, JALR) are resolved in EX.
// The two younger instructions (in IF/ID and ID/EX) are squashed, so a taken
// branch or jump costs 2 bubble cycles; a not-taken branch costs nothing.
// A load followed by an instruction that reads the loaded register costs
// 1 stall cycle. Everything else issues one instruction per cycle.
//
// HALT: when HALT reaches EX it squashes the younger instructions and stops
// fetching; the older instructions in MEM and WB complete. When HALT reaches
// WB, "halted" goes high and stays high until the core is reset. A HALT on
// a wrong path (behind a taken branch) is squashed and has no effect.
//
// Reset is synchronous and active-high. Every pipeline register is cleared,
// so the pipeline starts with NOPs (16'h0000 = add r0, r0, r0).

`default_nettype none

module mips_core #(
    parameter PCW = 6                       // PC width = log2(IMEM words)
)(
    input  wire           clk,
    input  wire           rst,              // synchronous, active-high

    // instruction memory (combinational read)
    output wire [PCW-1:0] imem_addr,
    input  wire [15:0]    imem_rdata,

    // data bus, MEM stage (combinational read, write at the clock edge)
    output wire [15:0]    dmem_addr,
    output wire [15:0]    dmem_wdata,
    output wire           dmem_we,
    input  wire [15:0]    dmem_rdata,

    output wire           halted
);

    localparam [15:0] NOP = 16'h0000;

    // =====================================================================
    // Declarations
    // =====================================================================

    // ---- IF ----
    reg  [PCW-1:0] pc;
    reg            stop_fetch;              // HALT has reached EX
    wire [PCW-1:0] pc_plus1;

    // ---- IF/ID ----
    reg  [15:0]    ifid_instr;
    reg  [PCW-1:0] ifid_pc1;                // address of the next instruction

    // ---- ID ----
    wire [2:0]     id_rs;
    wire [2:0]     id_rt;
    wire [15:0]    id_rs_val;
    wire [15:0]    id_rt_val;
    wire           id_reg_write, id_uses_rs, id_uses_rt, id_alu_src;
    wire [2:0]     id_dst;
    wire [3:0]     id_alu_ctl;
    wire [15:0]    id_imm;
    wire           id_mem_read, id_mem_write;
    wire           id_br_eq, id_br_ne, id_jump, id_jump_reg, id_link, id_halt;

    // ---- ID/EX ----
    reg            idex_reg_write, idex_mem_read, idex_mem_write;
    reg            idex_br_eq, idex_br_ne, idex_jump, idex_jump_reg;
    reg            idex_link, idex_halt, idex_alu_src;
    reg  [3:0]     idex_alu_ctl;
    reg  [2:0]     idex_rs, idex_rt, idex_dst;
    reg  [15:0]    idex_rs_val, idex_rt_val, idex_imm;
    reg  [PCW-1:0] idex_pc1;

    // ---- EX ----
    wire [1:0]     fwd_a, fwd_b;
    wire [15:0]    ex_a;                    // forwarded rs
    wire [15:0]    ex_rt;                   // forwarded rt (store data, compare)
    wire [15:0]    ex_b;                    // ALU B operand
    wire [15:0]    ex_alu_y;
    wire [15:0]    ex_link_val;
    wire [15:0]    ex_result;
    wire           ex_eq, ex_taken;
    wire [PCW-1:0] ex_br_target;
    wire [PCW-1:0] ex_target;

    // ---- EX/MEM ----
    reg            exmem_reg_write, exmem_mem_read, exmem_mem_write, exmem_halt;
    reg  [2:0]     exmem_dst;
    reg  [15:0]    exmem_result;            // ALU result / address / link value
    reg  [15:0]    exmem_wdata;             // store data

    // ---- MEM ----
    wire [15:0]    mem_value;

    // ---- MEM/WB ----
    reg            memwb_reg_write, memwb_halt;
    reg  [2:0]     memwb_dst;
    reg  [15:0]    memwb_data;

    reg            halted_r;

    // ---- hazard / control flow ----
    wire           stall;                   // load-use
    wire           redirect;                // taken branch or jump in EX
    wire           flush;                   // squash IF/ID and ID/EX

    // =====================================================================
    // IF
    // =====================================================================
    assign pc_plus1  = pc + 1'b1;
    assign imem_addr = pc;

    always @(posedge clk) begin
        if (rst) begin
            pc         <= {PCW{1'b0}};
            stop_fetch <= 1'b0;
            ifid_instr <= NOP;
            ifid_pc1   <= {PCW{1'b0}};
        end
        else begin
            // program counter
            if (redirect)
                pc <= ex_target;
            else if (!(stall || stop_fetch || idex_halt))
                pc <= pc_plus1;

            if (idex_halt)
                stop_fetch <= 1'b1;

            // IF/ID pipeline register
            if (flush || stop_fetch) begin
                ifid_instr <= NOP;
                ifid_pc1   <= {PCW{1'b0}};
            end
            else if (!stall) begin
                ifid_instr <= imem_rdata;
                ifid_pc1   <= pc_plus1;
            end
        end
    end

    // =====================================================================
    // ID
    // =====================================================================
    assign id_rs = ifid_instr[11:9];
    assign id_rt = ifid_instr[8:6];

    mips_control u_control (
        .instr     (ifid_instr),
        .reg_write (id_reg_write),
        .dst       (id_dst),
        .uses_rs   (id_uses_rs),
        .uses_rt   (id_uses_rt),
        .alu_ctl   (id_alu_ctl),
        .alu_src   (id_alu_src),
        .imm       (id_imm),
        .mem_read  (id_mem_read),
        .mem_write (id_mem_write),
        .br_eq     (id_br_eq),
        .br_ne     (id_br_ne),
        .jump      (id_jump),
        .jump_reg  (id_jump_reg),
        .link      (id_link),
        .halt      (id_halt)
    );

    mips_regfile u_regfile (
        .clk (clk),
        .rst (rst),
        .ra1 (id_rs),
        .ra2 (id_rt),
        .rd1 (id_rs_val),
        .rd2 (id_rt_val),
        .we  (memwb_reg_write),
        .wa  (memwb_dst),
        .wd  (memwb_data)
    );

    mips_hazard u_hazard (
        .id_rs         (id_rs),
        .id_rt         (id_rt),
        .id_uses_rs    (id_uses_rs),
        .id_uses_rt    (id_uses_rt),
        .ex_rs         (idex_rs),
        .ex_rt         (idex_rt),
        .ex_mem_read   (idex_mem_read),
        .ex_dst        (idex_dst),
        .mem_reg_write (exmem_reg_write),
        .mem_dst       (exmem_dst),
        .wb_reg_write  (memwb_reg_write),
        .wb_dst        (memwb_dst),
        .stall         (stall),
        .fwd_a         (fwd_a),
        .fwd_b         (fwd_b)
    );

    // ID/EX pipeline register. On a flush or a stall only the control bits
    // are cleared (bubble); the data fields do not matter then.
    always @(posedge clk) begin
        if (rst) begin
            idex_reg_write <= 1'b0;
            idex_mem_read  <= 1'b0;
            idex_mem_write <= 1'b0;
            idex_br_eq     <= 1'b0;
            idex_br_ne     <= 1'b0;
            idex_jump      <= 1'b0;
            idex_jump_reg  <= 1'b0;
            idex_link      <= 1'b0;
            idex_halt      <= 1'b0;
            idex_alu_src   <= 1'b0;
            idex_alu_ctl   <= 4'd0;
            idex_rs        <= 3'd0;
            idex_rt        <= 3'd0;
            idex_dst       <= 3'd0;
            idex_rs_val    <= 16'h0000;
            idex_rt_val    <= 16'h0000;
            idex_imm       <= 16'h0000;
            idex_pc1       <= {PCW{1'b0}};
        end
        else begin
            if (flush || stall) begin
                idex_reg_write <= 1'b0;
                idex_mem_read  <= 1'b0;
                idex_mem_write <= 1'b0;
                idex_br_eq     <= 1'b0;
                idex_br_ne     <= 1'b0;
                idex_jump      <= 1'b0;
                idex_jump_reg  <= 1'b0;
                idex_link      <= 1'b0;
                idex_halt      <= 1'b0;
            end
            else begin
                idex_reg_write <= id_reg_write;
                idex_mem_read  <= id_mem_read;
                idex_mem_write <= id_mem_write;
                idex_br_eq     <= id_br_eq;
                idex_br_ne     <= id_br_ne;
                idex_jump      <= id_jump;
                idex_jump_reg  <= id_jump_reg;
                idex_link      <= id_link;
                idex_halt      <= id_halt;
            end
            idex_alu_src   <= id_alu_src;
            idex_alu_ctl   <= id_alu_ctl;
            idex_rs        <= id_rs;
            idex_rt        <= id_rt;
            idex_dst       <= id_dst;
            idex_rs_val    <= id_rs_val;
            idex_rt_val    <= id_rt_val;
            idex_imm       <= id_imm;
            idex_pc1       <= ifid_pc1;
        end
    end

    // =====================================================================
    // EX
    // =====================================================================
    assign ex_a  = (fwd_a == 2'b10) ? exmem_result :
                   (fwd_a == 2'b01) ? memwb_data   : idex_rs_val;
    assign ex_rt = (fwd_b == 2'b10) ? exmem_result :
                   (fwd_b == 2'b01) ? memwb_data   : idex_rt_val;
    assign ex_b  = idex_alu_src ? idex_imm : ex_rt;

    mips_alu u_alu (
        .alu_ctl (idex_alu_ctl),
        .a       (ex_a),
        .b       (ex_b),
        .y       (ex_alu_y)
    );

    // branch / jump resolution
    assign ex_eq        = (ex_a == ex_rt);
    assign ex_taken     = (idex_br_eq && ex_eq) || (idex_br_ne && !ex_eq);
    assign redirect     = ex_taken || idex_jump || idex_jump_reg;
    assign flush        = redirect || idex_halt;
    assign ex_br_target = idex_pc1 + idex_imm[PCW-1:0];
    assign ex_target    = idex_jump_reg ? ex_a[PCW-1:0]    :
                          idex_jump     ? idex_imm[PCW-1:0] : ex_br_target;

    // JAL / JALR write the return address (zero-extended pc + 1)
    assign ex_link_val  = idex_pc1;
    assign ex_result    = idex_link ? ex_link_val : ex_alu_y;

    always @(posedge clk) begin
        if (rst) begin
            exmem_reg_write <= 1'b0;
            exmem_mem_read  <= 1'b0;
            exmem_mem_write <= 1'b0;
            exmem_halt      <= 1'b0;
            exmem_dst       <= 3'd0;
            exmem_result    <= 16'h0000;
            exmem_wdata     <= 16'h0000;
        end
        else begin
            exmem_reg_write <= idex_reg_write;
            exmem_mem_read  <= idex_mem_read;
            exmem_mem_write <= idex_mem_write;
            exmem_halt      <= idex_halt;
            exmem_dst       <= idex_dst;
            exmem_result    <= ex_result;
            exmem_wdata     <= ex_rt;
        end
    end

    // =====================================================================
    // MEM
    // =====================================================================
    assign dmem_addr  = exmem_result;
    assign dmem_wdata = exmem_wdata;
    assign dmem_we    = exmem_mem_write;
    assign mem_value  = exmem_mem_read ? dmem_rdata : exmem_result;

    always @(posedge clk) begin
        if (rst) begin
            memwb_reg_write <= 1'b0;
            memwb_halt      <= 1'b0;
            memwb_dst       <= 3'd0;
            memwb_data      <= 16'h0000;
        end
        else begin
            memwb_reg_write <= exmem_reg_write;
            memwb_halt      <= exmem_halt;
            memwb_dst       <= exmem_dst;
            memwb_data      <= mem_value;
        end
    end

    // =====================================================================
    // WB (register write happens inside mips_regfile) and status
    // =====================================================================
    always @(posedge clk) begin
        if (rst)
            halted_r <= 1'b0;
        else if (memwb_halt)
            halted_r <= 1'b1;
    end

    assign halted = halted_r;

endmodule

`default_nettype wire
