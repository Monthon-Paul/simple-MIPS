// mips_ram -- small flip-flop memory (no SRAM macro: the project rules allow
// digital cells only). One synchronous write port, one combinational read
// port. Used for both the instruction memory and the data memory.
//
// The contents are not reset: the program and the initial data are loaded
// through the programming port (see mips_top) before the core runs.

`default_nettype none

module mips_ram #(
    parameter AW = 6,    // address width: 2**AW words
    parameter DW = 16    // word width
)(
    input  wire          clk,
    // write port
    input  wire          we,
    input  wire [AW-1:0] waddr,
    input  wire [DW-1:0] wdata,
    // read port
    input  wire [AW-1:0] raddr,
    output wire [DW-1:0] rdata
);

    reg [DW-1:0] mem [0:(1<<AW)-1];

    always @(posedge clk) begin
        if (we)
            mem[waddr] <= wdata;
    end

    assign rdata = mem[raddr];

endmodule

`default_nettype wire
