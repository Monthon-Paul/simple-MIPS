// mips_io -- memory-mapped I/O of the mini-MIPS-16 (MEM stage).
//
// Selected when the data address has bit 15 set (0x8000-0xFFFF). The
// register is chosen by addr[1:0]; with r0 as the base, a negative offset
// reaches it directly, e.g. "sw r1, -1(r0)" writes GPIO_OUT.
//
//   addr[1:0]  address  name      access
//   2'b11      0xFFFF   GPIO_OUT  R/W   drives data_out, pulses out_valid
//   2'b10      0xFFFE   GPIO_IN   R     data_in pins, registered every cycle
//   2'b01      0xFFFD   CYCLE     R     cycles since the core left reset
//   2'b00      0xFFFC   -         R     reads 0
//
// Writes to the read-only registers are ignored.

`default_nettype none

module mips_io (
    input  wire        clk,
    input  wire        rst,        // core reset, synchronous, active-high
    // MEM-stage access (already qualified with addr[15])
    input  wire [1:0]  sel,        // addr[1:0]
    input  wire        we,
    input  wire [15:0] wdata,
    output reg  [15:0] rdata,
    // pins
    input  wire [15:0] gpio_in,
    output reg  [15:0] gpio_out,
    output reg         out_valid,
    // cycle counter enable (core running, not halted)
    input  wire        count_en
);

    localparam [1:0] SEL_OUT   = 2'b11;
    localparam [1:0] SEL_IN    = 2'b10;
    localparam [1:0] SEL_CYCLE = 2'b01;

    reg [15:0] gpio_in_q;
    reg [15:0] cycle;

    wire out_we = we && (sel == SEL_OUT);

    always @(posedge clk) begin
        if (rst) begin
            gpio_out  <= 16'h0000;
            out_valid <= 1'b0;
            gpio_in_q <= 16'h0000;
            cycle     <= 16'h0000;
        end
        else begin
            out_valid <= out_we;
            if (out_we)
                gpio_out <= wdata;
            gpio_in_q <= gpio_in;
            if (count_en)
                cycle <= cycle + 16'd1;
        end
    end

    always @* begin
        case (sel)
            SEL_OUT:   rdata = gpio_out;
            SEL_IN:    rdata = gpio_in_q;
            SEL_CYCLE: rdata = cycle;
            default:   rdata = 16'h0000;
        endcase
    end

endmodule

`default_nettype wire
