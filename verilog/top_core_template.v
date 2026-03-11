/*
 * Author: LAKKA Copiloted By Opus 4.6
 * Date: 2026-03-11
 * License: BSD 3-Clause
 * See LICENSE at project root for full terms.
 */

module top_core(
    input  wire        clk,
    input  wire        rst_n,

    // Request Peripherals Reset
    output reg   req_rst_n,

    // AHB Master Interface
    output wire [31:0] haddr,
    output wire [2:0]  hsize,
    output wire [1:0]  htrans,
    output wire [31:0] hwdata,
    output wire        hwrite,
    input  wire [31:0] hrdata,
    input  wire        hready,
    input  wire        hresp,

    // Debug
    input  wire        swclk,
    inout  wire        swdio,
    // For Monitoring SWDIO
    output wire        swdio_cp,

    input  wire        nmi,
    input  wire [3:0]  irq,
    input  wire        rxev
);

endmodule
