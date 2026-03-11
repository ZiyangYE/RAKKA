/*
 * Author: LAKKA Copiloted By Opus 4.6
 * Date: 2026-03-11
 * License: BSD 3-Clause
 * See LICENSE at project root for full terms.
 */

/*
 *  AHB-Lite Single-Cycle SRAM with Write Forwarding
 *  Designed for BRAM implementation on FPGA.
 */

module ahb_sram #(
    parameter ADDR_WIDTH = 14,
    parameter INIT_FILE  = "boot.hex"
)(
    input  wire        clk_i,
    input  wire        rst_n_i,
    
    // AHB-Lite Core Interface
    input  wire [31:0] h_addr,
    input  wire [ 2:0] h_size,
    input  wire [ 1:0] h_trans,
    input  wire        h_write,
    input  wire        h_sel,
    input  wire        h_ready,
    input  wire [31:0] h_wdata,
    
    output wire [31:0] h_rdata,
    output wire        h_ready_out,
    output wire        h_resp
);

    // --- Internal Memory ---
    localparam DEPTH = 1 << (ADDR_WIDTH - 2);
    reg [31:0] core_mem [0:DEPTH-1];

    // --- AHB State Tracking ---
    wire is_active = h_sel && h_trans[1] && h_ready;
    wire is_write  = is_active && h_write;
    wire is_read   = is_active && !h_write;

    // --- Byte Enable Generation ---
    function [3:0] get_be;
        input [ 2:0] size;
        input [31:0] addr;
        begin
            case (size)
                3'b000: // Byte
                    case (addr[1:0])
                        2'b00: get_be = 4'b0001;
                        2'b01: get_be = 4'b0010;
                        2'b10: get_be = 4'b0100;
                        2'b11: get_be = 4'b1000;
                    endcase
                3'b001: // Half-word
                    case (addr[1])
                        1'b0:  get_be = 4'b0011;
                        1'b1:  get_be = 4'b1100;
                    endcase
                default: // Word
                    get_be = 4'b1111;
            endcase
        end
    endfunction

    wire [3:0] current_be = get_be(h_size, h_addr);

    // --- Write Buffer for Hazards ---
    /*
     * Since we register the read address for BRAM, a read immediately following
     * a write to the same address will get old data. We use a write buffer to forward.
     */
    reg [ADDR_WIDTH-3:0] pending_waddr;
    reg [31:0]           pending_wdata;
    reg [ 3:0]           pending_be;
    reg                  pending_valid;
    reg                  w_data_phase;

    always @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            pending_waddr <= 0;
            pending_be    <= 0;
            pending_valid <= 0;
            w_data_phase  <= 0;
        end else begin
            if (is_write) begin
                pending_waddr <= h_addr[ADDR_WIDTH-1:2];
                pending_be    <= current_be;
                pending_valid <= 1;
                w_data_phase  <= 1;
            end else if (w_data_phase) begin
                w_data_phase  <= 0;
            end
        end
    end

    // Capture write data during data phase
    always @(posedge clk_i) begin
        if (w_data_phase) begin
            pending_wdata <= h_wdata;
        end
    end

    // --- Memory Operations ---
    reg [ADDR_WIDTH-3:0] raddr_reg;
    reg                  rd_phase_1, rd_phase_2;
    reg [31:0]           mem_rdata;

    // Synchronous memory access
    always @(posedge clk_i) begin
        // Read Port (registered address for BRAM inference)
        if (is_read) begin
            raddr_reg <= h_addr[ADDR_WIDTH-1:2];
        end
        mem_rdata <= core_mem[raddr_reg];

        // Write Port (actual memory update happens in data phase)
        if (w_data_phase) begin
            if (pending_be[0]) core_mem[pending_waddr][ 7: 0] <= h_wdata[ 7: 0];
            if (pending_be[1]) core_mem[pending_waddr][15: 8] <= h_wdata[15: 8];
            if (pending_be[2]) core_mem[pending_waddr][23:16] <= h_wdata[23:16];
            if (pending_be[3]) core_mem[pending_waddr][31:24] <= h_wdata[31:24];
        end
    end

    // --- Forwarding & Pipeline ---
    reg                  fwd_hit_q1, fwd_hit_q2;
    reg [ 3:0]           fwd_be_q1, fwd_be_q2;
    reg [31:0]           fwd_data_q1, fwd_data_q2;

    wire hit_pending = pending_valid && (h_addr[ADDR_WIDTH-1:2] == pending_waddr);

    always @(posedge clk_i or negedge rst_n_i) begin
        if (!rst_n_i) begin
            rd_phase_1 <= 0;
            rd_phase_2 <= 0;
            fwd_hit_q1 <= 0;
            fwd_hit_q2 <= 0;
        end else begin
            rd_phase_1 <= is_read;
            rd_phase_2 <= rd_phase_1;
            
            if (is_read) begin
                fwd_hit_q1 <= hit_pending;
                fwd_be_q1  <= pending_be;
            end
            fwd_hit_q2  <= fwd_hit_q1;
            fwd_be_q2   <= fwd_be_q1;
        end
    end

    // Forwarded data is captured when it becomes available
    // pending_wdata is valid 1 cycle after is_write.
    // If we have a read immediately after write, fwd_hit_q1 is correct.
    always @(posedge clk_i) begin
        if (rd_phase_1) begin
             fwd_data_q2 <= pending_wdata;
        end
    end

    // --- Wait State Logic ---
    // AHB Ready Out: 0 during read latency (2 cycle read)
    assign h_ready_out = !(rd_phase_1); 

    // Final Data selection with forwarding
    assign h_rdata = {
        (fwd_hit_q2 && fwd_be_q2[3]) ? fwd_data_q2[31:24] : mem_rdata[31:24],
        (fwd_hit_q2 && fwd_be_q2[2]) ? fwd_data_q2[23:16] : mem_rdata[23:16],
        (fwd_hit_q2 && fwd_be_q2[1]) ? fwd_data_q2[15: 8] : mem_rdata[15: 8],
        (fwd_hit_q2 && fwd_be_q2[0]) ? fwd_data_q2[ 7: 0] : mem_rdata[ 7: 0]
    };

    assign h_resp = 1'b0;

    // --- Initialization ---
    initial begin
        $readmemh(INIT_FILE, core_mem);
    end

endmodule
