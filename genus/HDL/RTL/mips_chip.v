// mips_chip -- pad-ring wrapper for the mini-MIPS-16 (mips_top).
//
// Same external ports as mips_top, so the testbenches can drive the chip
// pins directly. Each signal goes through one pad cell from the TSMC 180 nm
// pad library:
//   pad_in : .pad(<chip pin>)  -> .DataIn(<core input>)
//   pad_out: .DataOut(<core output>) -> .pad(<chip pin>)
//
// 28 input pads + 18 output pads = 46 signal pads. The 4 corner cells and the
// VDD/VSS supply pads (pad_corner / pad_vdd / pad_gnd) are added to the gate
// netlist after synthesis by "./tapeout.sh prep", giving
// 48 pads + 4 corners (limit: 60 pads).
//
// Pad instance names are flat on purpose: they are used verbatim in
// innovus/SCRIPTS/mips_chip.io.

module mips_chip (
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

    // core-side nets
    wire        clk_PAD, rst_n_PAD, prog_en_PAD, prog_we_PAD;
    wire [7:0]  prog_addr_PAD;
    wire [15:0] data_in_PAD;
    wire [15:0] data_out_PAD;
    wire        out_valid_PAD, halted_PAD;

    // ---------------- input pads (28) ----------------
    pad_in clk_pad      (.pad(clk),      .DataIn(clk_PAD));
    pad_in rst_n_pad    (.pad(rst_n),    .DataIn(rst_n_PAD));
    pad_in prog_en_pad  (.pad(prog_en),  .DataIn(prog_en_PAD));
    pad_in prog_we_pad  (.pad(prog_we),  .DataIn(prog_we_PAD));

    pad_in prog_addr_pad_0 (.pad(prog_addr[0]), .DataIn(prog_addr_PAD[0]));
    pad_in prog_addr_pad_1 (.pad(prog_addr[1]), .DataIn(prog_addr_PAD[1]));
    pad_in prog_addr_pad_2 (.pad(prog_addr[2]), .DataIn(prog_addr_PAD[2]));
    pad_in prog_addr_pad_3 (.pad(prog_addr[3]), .DataIn(prog_addr_PAD[3]));
    pad_in prog_addr_pad_4 (.pad(prog_addr[4]), .DataIn(prog_addr_PAD[4]));
    pad_in prog_addr_pad_5 (.pad(prog_addr[5]), .DataIn(prog_addr_PAD[5]));
    pad_in prog_addr_pad_6 (.pad(prog_addr[6]), .DataIn(prog_addr_PAD[6]));
    pad_in prog_addr_pad_7 (.pad(prog_addr[7]), .DataIn(prog_addr_PAD[7]));

    pad_in data_in_pad_0  (.pad(data_in[0]),  .DataIn(data_in_PAD[0]));
    pad_in data_in_pad_1  (.pad(data_in[1]),  .DataIn(data_in_PAD[1]));
    pad_in data_in_pad_2  (.pad(data_in[2]),  .DataIn(data_in_PAD[2]));
    pad_in data_in_pad_3  (.pad(data_in[3]),  .DataIn(data_in_PAD[3]));
    pad_in data_in_pad_4  (.pad(data_in[4]),  .DataIn(data_in_PAD[4]));
    pad_in data_in_pad_5  (.pad(data_in[5]),  .DataIn(data_in_PAD[5]));
    pad_in data_in_pad_6  (.pad(data_in[6]),  .DataIn(data_in_PAD[6]));
    pad_in data_in_pad_7  (.pad(data_in[7]),  .DataIn(data_in_PAD[7]));
    pad_in data_in_pad_8  (.pad(data_in[8]),  .DataIn(data_in_PAD[8]));
    pad_in data_in_pad_9  (.pad(data_in[9]),  .DataIn(data_in_PAD[9]));
    pad_in data_in_pad_10 (.pad(data_in[10]), .DataIn(data_in_PAD[10]));
    pad_in data_in_pad_11 (.pad(data_in[11]), .DataIn(data_in_PAD[11]));
    pad_in data_in_pad_12 (.pad(data_in[12]), .DataIn(data_in_PAD[12]));
    pad_in data_in_pad_13 (.pad(data_in[13]), .DataIn(data_in_PAD[13]));
    pad_in data_in_pad_14 (.pad(data_in[14]), .DataIn(data_in_PAD[14]));
    pad_in data_in_pad_15 (.pad(data_in[15]), .DataIn(data_in_PAD[15]));

    // ---------------- mini-MIPS-16 core system ----------------
    mips_top u_mips (
        .clk       (clk_PAD),
        .rst_n     (rst_n_PAD),
        .prog_en   (prog_en_PAD),
        .prog_we   (prog_we_PAD),
        .prog_addr (prog_addr_PAD),
        .data_in   (data_in_PAD),
        .data_out  (data_out_PAD),
        .out_valid (out_valid_PAD),
        .halted    (halted_PAD)
    );

    // ---------------- output pads (18) ----------------
    pad_out data_out_pad_0  (.DataOut(data_out_PAD[0]),  .pad(data_out[0]));
    pad_out data_out_pad_1  (.DataOut(data_out_PAD[1]),  .pad(data_out[1]));
    pad_out data_out_pad_2  (.DataOut(data_out_PAD[2]),  .pad(data_out[2]));
    pad_out data_out_pad_3  (.DataOut(data_out_PAD[3]),  .pad(data_out[3]));
    pad_out data_out_pad_4  (.DataOut(data_out_PAD[4]),  .pad(data_out[4]));
    pad_out data_out_pad_5  (.DataOut(data_out_PAD[5]),  .pad(data_out[5]));
    pad_out data_out_pad_6  (.DataOut(data_out_PAD[6]),  .pad(data_out[6]));
    pad_out data_out_pad_7  (.DataOut(data_out_PAD[7]),  .pad(data_out[7]));
    pad_out data_out_pad_8  (.DataOut(data_out_PAD[8]),  .pad(data_out[8]));
    pad_out data_out_pad_9  (.DataOut(data_out_PAD[9]),  .pad(data_out[9]));
    pad_out data_out_pad_10 (.DataOut(data_out_PAD[10]), .pad(data_out[10]));
    pad_out data_out_pad_11 (.DataOut(data_out_PAD[11]), .pad(data_out[11]));
    pad_out data_out_pad_12 (.DataOut(data_out_PAD[12]), .pad(data_out[12]));
    pad_out data_out_pad_13 (.DataOut(data_out_PAD[13]), .pad(data_out[13]));
    pad_out data_out_pad_14 (.DataOut(data_out_PAD[14]), .pad(data_out[14]));
    pad_out data_out_pad_15 (.DataOut(data_out_PAD[15]), .pad(data_out[15]));

    pad_out out_valid_pad (.DataOut(out_valid_PAD), .pad(out_valid));
    pad_out halted_pad    (.DataOut(halted_PAD),    .pad(halted));

endmodule
