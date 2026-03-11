/*
 * Author: LAKKA Copiloted By Opus 4.6
 * Date: 2026-03-11
 * License: BSD 3-Clause
 * See LICENSE at project root for full terms.
 */

`timescale 1ns / 1ps


module top(
    input wire rst_n,
    input wire clk,

    // Debug
    input  wire swclk,
    inout  wire swdio,

    // For Debug Debugging
    output wire swclk_cp,
    output wire swdio_cp
);
    wire [7:0] gpio_io;

    reg rst_sync = 0;
    reg [3:0] rst_cnt = 0;
    
    wire req_rst_n;

    wire gpio_int;
    wire nmi = 0;
    wire rxev = 0;
    wire [3:0] ints = 4'd0;

    // AHB signals from Core
    wire [31:0] haddr ;
    wire [2:0]  hsize ;
    wire [1:0]  htrans ;
    wire [31:0] hwdata ;
    wire        hwrite ;
    wire [31:0] hrdata ;
    wire        hready_slaves ;
    wire        hresp ;

    // Peripheral signals
    wire        hsel_sram;
    wire        hsel_gpio;

    wire [31:0] hrdata_sram;
    wire        hreadyout_sram;
    wire        hresp_sram;

    wire [31:0] hrdata_gpio;
    wire        hreadyout_gpio;
    wire        hresp_gpio;


    (*mark_debug = "true"*)reg zcap_reg_swclk ;
    (*mark_debug = "true"*)reg zcap_reg_swdio ;
    (*mark_debug = "true"*)reg zcap_reg_rst_n ;
    (*mark_debug = "true"*)reg [31:0] zcap_reg_haddr ;
    (*mark_debug = "true"*)reg [2:0]  zcap_reg_hsize ;
    (*mark_debug = "true"*)reg [1:0]  zcap_reg_htrans ;
    (*mark_debug = "true"*)reg [31:0] zcap_reg_hwdata ;
    (*mark_debug = "true"*)reg        zcap_reg_hwrite ;
    (*mark_debug = "true"*)reg [31:0] zcap_reg_hrdata ;
    (*mark_debug = "true"*)reg        zcap_reg_hready_slaves ;
    (*mark_debug = "true"*)reg        zcap_reg_hresp ;
    (*mark_debug = "true"*)reg        zcap_reg_hsel_sram ;
    (*mark_debug = "true"*)reg        zcap_reg_hsel_gpio ;
    (*mark_debug = "true"*)reg [31:0] zcap_reg_hrdata_sram ;
    (*mark_debug = "true"*)reg [31:0] zcap_reg_hrdata_gpio ;
    (*mark_debug = "true"*)reg [7:0]  zcap_reg_gpio_io ;

    always @(posedge clk) begin
            zcap_reg_swclk <= swclk;
            zcap_reg_swdio <= swdio_cp;
            zcap_reg_rst_n <= req_rst_n;
            zcap_reg_haddr <= haddr;
            zcap_reg_hsize <= hsize;
            zcap_reg_htrans <= htrans;
            zcap_reg_hwdata <= hwdata;
            zcap_reg_hwrite <= hwrite;
            zcap_reg_hrdata <= hrdata;
            zcap_reg_hready_slaves <= hready_slaves;
            zcap_reg_hresp <= hresp;
            zcap_reg_hsel_sram <= hsel_sram;
            zcap_reg_hsel_gpio <= hsel_gpio;
            zcap_reg_hrdata_sram <= hrdata_sram;
            zcap_reg_hrdata_gpio <= hrdata_gpio;
            zcap_reg_gpio_io <= gpio_io;
    end

    
    always@(posedge clk)begin
        if(rst_n)begin
            if(rst_cnt == 15)
                rst_sync <= 1;
            else
                rst_cnt <= rst_cnt +1;
        end else begin
            rst_cnt <= 0;
            rst_sync <= 0;
        end
    end

    assign swclk_cp = swclk;

    // Core Instantiation
    top_core cpu (
        .clk(clk),
        .rst_n(rst_sync),
        .haddr(haddr),
        .hsize(hsize),
        .htrans(htrans),
        .hwdata(hwdata),
        .hwrite(hwrite),
        .hrdata(hrdata),
        .hready(hready_slaves),
        .hresp(hresp),
        .swclk(swclk),
        .swdio(swdio),
        .swdio_cp(swdio_cp),
        .req_rst_n(req_rst_n),
        .nmi(nmi),
        .irq(ints),
        .rxev(rxev)
    );

    // AHB Interconnect
    fast_ahb_switch #(
        .ADDR_BASE_0(32'h00000000), .ADDR_MASK_0(18), .EN_0(1), // SRAM 16KB
        .ADDR_BASE_1(32'h40000000), .ADDR_MASK_1(12), .EN_1(1), // GPIO
        .EN_2(0),
        .EN_3(0)
    ) interc (
        .ic_clk(clk),
        .ic_rst_n(req_rst_n),
        .m_haddr(haddr),
        .m_htrans(htrans),
        .m_hready(hready_slaves),
        .m_hresp(hresp),
        .m_hrdata(hrdata),

        .p0_hsel(hsel_sram),
        .p0_hrdata(hrdata_sram),
        .p0_hready(hreadyout_sram),
        .p0_hresp(hresp_sram),

        .p1_hsel(hsel_gpio),
        .p1_hrdata(hrdata_gpio),
        .p1_hready(hreadyout_gpio),
        .p1_hresp(hresp_gpio),

        .p2_hsel(),
        .p2_hrdata(32'h0),
        .p2_hready(1'b1),
        .p2_hresp(1'b0),

        .p3_hsel(),
        .p3_hrdata(32'h0),
        .p3_hready(1'b1),
        .p3_hresp(1'b0)
    );

    // SRAM Implementation
    ahb_sram #(
        .ADDR_WIDTH(14) // 16KB
    ) ram (
        .clk_i(clk),
        .rst_n_i(req_rst_n),
        .h_addr(haddr),
        .h_size(hsize),
        .h_trans(htrans),
        .h_write(hwrite),
        .h_sel(hsel_sram),
        .h_ready(hready_slaves),
        .h_wdata(hwdata),
        .h_rdata(hrdata_sram),
        .h_ready_out(hreadyout_sram),
        .h_resp(hresp_sram)
    );

    // GPIO Implementation
    ahb_gpio gpio (
        .clk_i(clk),
        .rst_n_i(req_rst_n),
        .h_addr(haddr),
        .h_size(hsize),
        .h_trans(htrans),
        .h_write(hwrite),
        .h_sel(hsel_gpio),
        .h_ready(hready_slaves),
        .h_wdata(hwdata),
        .h_rdata(hrdata_gpio),
        .h_ready_out(hreadyout_gpio),
        .h_resp(hresp_gpio),
        .gpio_io(gpio_io),
        .irq_o(gpio_int)
    );
    
endmodule
