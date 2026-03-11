/*
 * Author: LAKKA Copiloted By Opus 4.6
 * Date: 2026-03-11
 * License: BSD 3-Clause
 * See LICENSE at project root for full terms.
 */

/* =============================================================================
 *   Entity: fast_ahb_switch
 *   Description: 
 *     A lightweight, 4-port AHB-Lite interconnect switch with registered
 *     selection for data phase path isolation.
 * ============================================================================= */

module fast_ahb_switch #(
    parameter [31:0] ADDR_BASE_0 = 32'h0, parameter [31:0] ADDR_MASK_0 = 0, parameter EN_0 = 1,
    parameter [31:0] ADDR_BASE_1 = 32'h0, parameter [31:0] ADDR_MASK_1 = 0, parameter EN_1 = 1,
    parameter [31:0] ADDR_BASE_2 = 32'h0, parameter [31:0] ADDR_MASK_2 = 0, parameter EN_2 = 1,
    parameter [31:0] ADDR_BASE_3 = 32'h0, parameter [31:0] ADDR_MASK_3 = 0, parameter EN_3 = 1
)(
    // Global signals
    input  wire        ic_clk,
    input  wire        ic_rst_n,

    // Bus Master Interface
    input  wire [31:0] m_haddr,
    input  wire [1:0]  m_htrans,
    output wire [31:0] m_hrdata,
    output wire        m_hready,
    output wire        m_hresp,

    // Port 0 
    output wire        p0_hsel,
    input  wire [31:0] p0_hrdata,
    input  wire        p0_hready,
    input  wire        p0_hresp,

    // Port 1
    output wire        p1_hsel,
    input  wire [31:0] p1_hrdata,
    input  wire        p1_hready,
    input  wire        p1_hresp,

    // Port 2
    output wire        p2_hsel,
    input  wire [31:0] p2_hrdata,
    input  wire        p2_hready,
    input  wire        p2_hresp,

    // Port 3
    output wire        p3_hsel,
    input  wire [31:0] p3_hrdata,
    input  wire        p3_hready,
    input  wire        p3_hresp
);

    // AHB HTRANS definitions
    localparam TR_IDLE   = 2'b00;
    localparam TR_BUSY   = 2'b01;
    localparam TR_NONSEQ = 2'b10;
    localparam TR_SEQ    = 2'b11;

    // --- Stage 1: Address Decoding ---
    wire match_0 = EN_0 && (m_haddr[31:ADDR_MASK_0] == ADDR_BASE_0[31:ADDR_MASK_0]);
    wire match_1 = EN_1 && (m_haddr[31:ADDR_MASK_1] == ADDR_BASE_1[31:ADDR_MASK_1]);
    wire match_2 = EN_2 && (m_haddr[31:ADDR_MASK_2] == ADDR_BASE_2[31:ADDR_MASK_2]);
    wire match_3 = EN_3 && (m_haddr[31:ADDR_MASK_3] == ADDR_BASE_3[31:ADDR_MASK_3]);
    
    // Internal Default Slave select
    wire def_sel = !(match_0 || match_1 || match_2 || match_3);

    assign p0_hsel = match_0;
    assign p1_hsel = match_1;
    assign p2_hsel = match_2;
    assign p3_hsel = match_3;

    // --- Stage 2: Default Slave State Machine ---
    // Handle 2-cycle ERROR response
    reg [1:0] def_state;
    localparam S_IDLE   = 2'b00;
    localparam S_ERROR1 = 2'b01; 
    localparam S_ERROR2 = 2'b10;

    always @(posedge ic_clk or negedge ic_rst_n) begin
        if (!ic_rst_n) begin
            def_state <= S_IDLE;
        end else begin
            case (def_state)
                S_IDLE: begin
                    // When unmapped address is accessed and HTRANS is valid
                    if (def_sel && (m_htrans == TR_NONSEQ || m_htrans == TR_SEQ) && m_hready)
                        def_state <= S_ERROR1;
                end
                S_ERROR1: begin
                    def_state <= S_ERROR2;
                end
                S_ERROR2: begin
                    def_state <= S_IDLE;
                end
                default: def_state <= S_IDLE;
            endcase
        end
    end

    wire def_hready = (def_state != S_ERROR1);
    wire def_hresp  = (def_state != S_IDLE);

    // --- Stage 3: Data Phase Selection Registration ---
    reg [4:0] route_q; // [4]=Default Slave, [3:0]=Ports p3-p0
    always @(posedge ic_clk or negedge ic_rst_n) begin
        if (!ic_rst_n) begin
            route_q <= 5'b00001; // Default to port 0 on reset
        end else if (m_hready && m_htrans[1]) begin
            route_q <= {def_sel, match_3, match_2, match_1, match_0};
        end
    end

    // --- Stage 4: Output Multiplexing ---
    assign m_hrdata = route_q[0] ? p0_hrdata :
                      route_q[1] ? p1_hrdata :
                      route_q[2] ? p2_hrdata :
                      route_q[3] ? p3_hrdata : 32'h0;

    assign m_hready = route_q[0] ? p0_hready :
                      route_q[1] ? p1_hready :
                      route_q[2] ? p2_hready :
                      route_q[3] ? p3_hready :
                      route_q[4] ? def_hready : 1'b1;

    assign m_hresp  = route_q[0] ? p0_hresp :
                      route_q[1] ? p1_hresp :
                      route_q[2] ? p2_hresp :
                      route_q[3] ? p3_hresp :
                      route_q[4] ? def_hresp : 1'b0;

endmodule
