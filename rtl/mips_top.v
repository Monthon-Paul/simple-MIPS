// mips_top -- mini-MIPS-16 system: pipelined core, flip-flop instruction and
// data memories, memory-mapped I/O and a programming port.
//
// This is the unpadded design.
// genus/HDL/RTL/mips_chip.v wraps it with the pad ring and keeps the same
// ports, so every testbench can drive either one.
//
// Two modes, selected by prog_en:
//
//   prog_en = 1  programming mode. The core is held in reset. A word can be
//                written with prog_we, or read back on data_out one cycle
//                after prog_addr is applied:
//                  prog_addr[7] = 0 : instruction memory, word prog_addr[6:0]
//                  prog_addr[7] = 1 : data memory,        word prog_addr[6:0]
//                Write: prog_addr, data_in and prog_we = 1 at a rising edge.
//
//   prog_en = 0  run mode. The core starts at PC 0 one cycle after prog_en
//                falls (registered reset) and runs until it executes HALT,
//                then "halted" goes high.
//                data_in  -> GPIO_IN register   (lw  rt, -2(r0))
//                data_out <- GPIO_OUT register  (sw  rt, -1(r0)); out_valid
//                            pulses for one cycle with every new word.
//
// rst_n (synchronous, active-low) resets the core and the I/O registers. It
// does not clear the memories. Entering programming mode also resets the
// core, so every run starts from PC = 0 with all registers 0.

`default_nettype none

module mips_top #(
    parameter IMEM_AW = 6,   // 64 instruction words (max 7: prog_addr[6:0])
    parameter DMEM_AW = 5    // 32 data words        (max 7: prog_addr[6:0])
)(
    input  wire        clk,
    input  wire        rst_n,
    input  wire        prog_en,
    input  wire        prog_we,
    input  wire [7:0]  prog_addr,
    input  wire [15:0] data_in,
    output wire [15:0] data_out,
    output wire        out_valid,
    output wire        halted
);

    // ---------------------------------------------------------------------
    // Core reset: registered, so the large reset net starts at a flip-flop
    // ---------------------------------------------------------------------
    reg core_rst;
    always @(posedge clk)
        core_rst <= ~rst_n | prog_en;

    // ---------------------------------------------------------------------
    // Core
    // ---------------------------------------------------------------------
    wire [IMEM_AW-1:0] core_imem_addr;
    wire [15:0]        imem_rdata;
    wire [15:0]        core_dmem_addr;
    wire [15:0]        core_dmem_wdata;
    wire               core_dmem_we;
    wire [15:0]        core_dmem_rdata;

    mips_core #(
        .PCW (IMEM_AW)
    ) u_core (
        .clk        (clk),
        .rst        (core_rst),
        .imem_addr  (core_imem_addr),
        .imem_rdata (imem_rdata),
        .dmem_addr  (core_dmem_addr),
        .dmem_wdata (core_dmem_wdata),
        .dmem_we    (core_dmem_we),
        .dmem_rdata (core_dmem_rdata),
        .halted     (halted)
    );

    // ---------------------------------------------------------------------
    // Instruction memory: written only by the programming port
    // ---------------------------------------------------------------------
    wire               prog_dmem  = prog_addr[7];
    wire               imem_we    = prog_en & prog_we & ~prog_dmem;
    wire [IMEM_AW-1:0] imem_raddr = prog_en ? prog_addr[IMEM_AW-1:0] : core_imem_addr;

    mips_ram #(
        .AW (IMEM_AW),
        .DW (16)
    ) u_imem (
        .clk   (clk),
        .we    (imem_we),
        .waddr (prog_addr[IMEM_AW-1:0]),
        .wdata (data_in),
        .raddr (imem_raddr),
        .rdata (imem_rdata)
    );

    // ---------------------------------------------------------------------
    // Data memory (0x0000-0x7FFF, word address aliased to DMEM_AW bits) and
    // I/O (0x8000-0xFFFF)
    // ---------------------------------------------------------------------
    wire               is_io       = core_dmem_addr[15];
    wire               core_ram_we = core_dmem_we & ~is_io & ~prog_en;
    wire               core_io_we  = core_dmem_we &  is_io & ~prog_en;

    wire               dmem_we    = prog_en ? (prog_we & prog_dmem) : core_ram_we;
    wire [DMEM_AW-1:0] dmem_addr  = prog_en ? prog_addr[DMEM_AW-1:0]
                                            : core_dmem_addr[DMEM_AW-1:0];
    wire [15:0]        dmem_wdata = prog_en ? data_in : core_dmem_wdata;
    wire [15:0]        dmem_rdata;

    mips_ram #(
        .AW (DMEM_AW),
        .DW (16)
    ) u_dmem (
        .clk   (clk),
        .we    (dmem_we),
        .waddr (dmem_addr),
        .wdata (dmem_wdata),
        .raddr (dmem_addr),
        .rdata (dmem_rdata)
    );

    wire [15:0] io_rdata;
    wire [15:0] gpio_out;

    mips_io u_io (
        .clk       (clk),
        .rst       (core_rst),
        .sel       (core_dmem_addr[1:0]),
        .we        (core_io_we),
        .wdata     (core_dmem_wdata),
        .rdata     (io_rdata),
        .gpio_in   (data_in),
        .gpio_out  (gpio_out),
        .out_valid (out_valid),
        .count_en  (~halted)
    );

    assign core_dmem_rdata = is_io ? io_rdata : dmem_rdata;

    // ---------------------------------------------------------------------
    // Programming-mode read-back
    // ---------------------------------------------------------------------
    reg [15:0] rb_data;
    always @(posedge clk) begin
        if (prog_en)
            rb_data <= prog_dmem ? dmem_rdata : imem_rdata;
    end

    assign data_out = prog_en ? rb_data : gpio_out;

endmodule

`default_nettype wire
