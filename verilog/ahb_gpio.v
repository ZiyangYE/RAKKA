/*
 * Author: LAKKA Copiloted By Opus 4.6
 * Date: 2026-03-11
 * License: BSD 3-Clause
 * See LICENSE at project root for full terms.
 */

/*
 * AHB-Lite 8-bit GPIO Module for FPGA
 * Features:
 * - 8-bit bidirectional IOs
 * - Per-bit Output Enable (OE)
 * - Per-bit Interrupt Enable and Configurable Type (Rising, Falling, High, Low)
 * - Global Interrupt Enable
 */

module ahb_gpio (
    input  wire        clk_i,
    input  wire        rst_n_i,
    
    // AHB-Lite Interface
    input  wire [31:0] h_addr,
    input  wire [ 2:0] h_size,
    input  wire [ 1:0] h_trans,
    input  wire        h_write,
    input  wire        h_sel,
    input  wire        h_ready,
    input  wire [31:0] h_wdata,
    
    output reg  [31:0] h_rdata,
    output wire        h_ready_out,
    output wire        h_resp,
    
    // GPIO Pins
    inout  wire [ 7:0] gpio_io,
    
    // Interrupt Output
    output wire        irq_o
);

    // --- GPIO Tri-state logic ---
    wire [7:0] gpio_in;
    reg  [7:0] gpio_out;
    reg  [7:0] gpio_oe;
    
    genvar i;
    generate
        for (i = 0; i < 8; i = i + 1) begin : gpio_tri
            assign gpio_io[i] = gpio_oe[i] ? gpio_out[i] : 1'bz;
            assign gpio_in[i] = gpio_io[i];
        end
    endgenerate

    // --- AHB State Tracking ---
    reg [31:0] addr_reg;
    reg        write_reg;
    reg        sel_reg;
    
    wire is_active = h_sel && h_trans[1] && h_ready;
    
    always @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            addr_reg  <= 32'h0;
            write_reg <= 1'b0;
            sel_reg   <= 1'b0;
        end else if (h_ready) begin
            addr_reg  <= h_addr;
            write_reg <= h_write;
            sel_reg   <= is_active;
        end
    end

    // --- Register Map Logic ---
    reg [ 7:0] irq_en;
    reg [15:0] irq_cfg; // 2 bits per pin: 00:Rise, 01:Fall, 10:High, 11:Low
    reg [ 7:0] irq_stat;
    reg        global_irq_en;

    // DATA_IN Synchronization
    reg [7:0] gpio_in_sync_0, gpio_in_sync_1, gpio_in_sync_2;
    always @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            gpio_in_sync_0 <= 8'h0;
            gpio_in_sync_1 <= 8'h0;
            gpio_in_sync_2 <= 8'h0;
        end else begin
            gpio_in_sync_0 <= gpio_in;
            gpio_in_sync_1 <= gpio_in_sync_0;
            gpio_in_sync_2 <= gpio_in_sync_1;
        end
    end

    // Interrupt Detection Logic
    wire [7:0] irq_event;
    generate
        for (i = 0; i < 8; i = i + 1) begin : irq_det
            wire rise =  gpio_in_sync_1[i] && !gpio_in_sync_2[i];
            wire fall = !gpio_in_sync_1[i] &&  gpio_in_sync_2[i];
            wire high =  gpio_in_sync_1[i];
            wire low  = !gpio_in_sync_1[i];
            
            assign irq_event[i] = (irq_cfg[2*i+1:2*i] == 2'b00) ? rise :
                                  (irq_cfg[2*i+1:2*i] == 2'b01) ? fall :
                                  (irq_cfg[2*i+1:2*i] == 2'b10) ? high : low;
        end
    endgenerate

    // Interrupt Status Register (W1C)
    always @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            irq_stat <= 8'h0;
        end else begin
            // Set by event
            irq_stat <= irq_stat | (irq_event & irq_en);
            
            // Clear by write
            if (sel_reg && write_reg && (addr_reg[4:0] == 5'h14)) begin
                irq_stat <= (irq_stat | (irq_event & irq_en)) & ~h_wdata[7:0];
            end
        end
    end

    assign irq_o = global_irq_en && (|irq_stat);

    // Register Writes
    always @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            gpio_out      <= 8'h0;
            gpio_oe       <= 8'h0;
            irq_en        <= 8'h0;
            irq_cfg       <= 16'h0;
            global_irq_en <= 1'b0;
        end else if (sel_reg && write_reg) begin
            case (addr_reg[4:0])
                5'h04: gpio_out      <= h_wdata[7:0];
                5'h08: gpio_oe       <= h_wdata[7:0];
                5'h0C: irq_en        <= h_wdata[7:0];
                5'h10: irq_cfg       <= h_wdata[15:0];
                5'h18: global_irq_en <= h_wdata[0];
                default: ;
            endcase
        end
    end

    // Register Reads
    always @(*) begin
        case (addr_reg[4:0])
            5'h00: h_rdata = {24'h0, gpio_in_sync_1};
            5'h04: h_rdata = {24'h0, gpio_out};
            5'h08: h_rdata = {24'h0, gpio_oe};
            5'h0C: h_rdata = {24'h0, irq_en};
            5'h10: h_rdata = {16'h0, irq_cfg};
            5'h14: h_rdata = {24'h0, irq_stat};
            5'h18: h_rdata = {31'h0, global_irq_en};
            default: h_rdata = 32'h0;
        endcase
    end

    assign h_ready_out = 1'b1; // Always ready
    assign h_resp      = 1'b0; // OKAY response

endmodule
