// mips_regfile -- 8 x 16-bit register file, 2 read ports, 1 write port.
//
// r0 always reads 0 and is never written. Built from flip-flops (no SRAM).
// Reads are combinational. A write in WB and a read of the same register in
// ID in the same cycle return the new value (write-through bypass), so the
// pipeline needs no extra WB -> ID forwarding.
// Reset is synchronous and active-high (core reset).

`default_nettype none

module mips_regfile (
    input  wire        clk,
    input  wire        rst,
    // read ports (ID stage)
    input  wire [2:0]  ra1,
    input  wire [2:0]  ra2,
    output wire [15:0] rd1,
    output wire [15:0] rd2,
    // write port (WB stage)
    input  wire        we,
    input  wire [2:0]  wa,
    input  wire [15:0] wd
);

    reg [15:0] regs [0:7];   // regs[0] is never written and never read
    integer i;

    always @(posedge clk) begin
        if (rst) begin
            for (i = 0; i < 8; i = i + 1)
                regs[i] <= 16'h0000;
        end
        else if (we && (wa != 3'd0)) begin
            regs[wa] <= wd;
        end
    end

    wire wr_live = we && (wa != 3'd0);

    assign rd1 = (ra1 == 3'd0)            ? 16'h0000 :
                 (wr_live && (wa == ra1)) ? wd       : regs[ra1];
    assign rd2 = (ra2 == 3'd0)            ? 16'h0000 :
                 (wr_live && (wa == ra2)) ? wd       : regs[ra2];

endmodule

`default_nettype wire
