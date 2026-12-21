`timescale 1ns/1ps

//=============================================================================
// Full-Duplex 8-bit SPI Master with 4-Byte TX/RX FIFOs & Mode 0..3 Support
//   - Synthesizable Verilog-2001 (Cadence RC v12.10 & EDI 13.10 friendly)
//   - Target size: ~350-500 standard cells on GPDK045
//   - Features:
//       * Programmable SCLK half-period divider (clk_div)
//       * Configurable CPOL / CPHA (SPI modes 0, 1, 2, 3)
//       * 4-entry TX FIFO and 4-entry RX FIFO
//       * Active-low chip select (spi_cs_n)
//=============================================================================
module spi_master (
    input  wire       clk,
    input  wire       rst_n,

    // Configuration
    input  wire [7:0] clk_div,    // SCLK half-period in clk cycles (min 1)
    input  wire       cpol,       // Clock polarity
    input  wire       cpha,       // Clock phase

    // TX FIFO write interface
    input  wire       tx_wr_en,
    input  wire [7:0] tx_wr_data,
    output wire       tx_full,
    output wire       tx_empty,

    // RX FIFO read interface
    input  wire       rx_rd_en,
    output wire [7:0] rx_rd_data,
    output wire       rx_full,
    output wire       rx_empty,

    // Status
    output wire       busy,

    // SPI pins
    output reg        spi_sclk,
    output reg        spi_mosi,
    input  wire       spi_miso,
    output reg        spi_cs_n
);

    // ------------------------------------------------------------------------
    // 4-byte TX FIFO
    // ------------------------------------------------------------------------
    reg [7:0] tx_mem [0:3];
    reg [1:0] tx_wptr, tx_rptr;
    reg [2:0] tx_cnt;
    wire      tx_pop;

    assign tx_full  = (tx_cnt == 3'd4);
    assign tx_empty = (tx_cnt == 3'd0);
    wire   tx_push  = tx_wr_en && !tx_full;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            tx_wptr   <= 2'd0;
            tx_rptr   <= 2'd0;
            tx_cnt    <= 3'd0;
            tx_mem[0] <= 8'd0;
            tx_mem[1] <= 8'd0;
            tx_mem[2] <= 8'd0;
            tx_mem[3] <= 8'd0;
        end else begin
            if (tx_push) begin
                tx_mem[tx_wptr] <= tx_wr_data;
                tx_wptr <= tx_wptr + 2'd1;
            end
            if (tx_pop) begin
                tx_rptr <= tx_rptr + 2'd1;
            end
            case ({tx_push, tx_pop})
                2'b10: tx_cnt <= tx_cnt + 3'd1;
                2'b01: tx_cnt <= tx_cnt - 3'd1;
                default: tx_cnt <= tx_cnt;
            endcase
        end
    end

    // ------------------------------------------------------------------------
    // 4-byte RX FIFO
    // ------------------------------------------------------------------------
    reg [7:0] rx_mem [0:3];
    reg [1:0] rx_wptr, rx_rptr;
    reg [2:0] rx_cnt;
    reg       rx_push;
    reg [7:0] rx_push_data;

    assign rx_full    = (rx_cnt == 3'd4);
    assign rx_empty   = (rx_cnt == 3'd0);
    assign rx_rd_data = rx_mem[rx_rptr];
    wire   rx_pop     = rx_rd_en && !rx_empty;
    wire   rx_do_push = rx_push && !rx_full;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            rx_wptr   <= 2'd0;
            rx_rptr   <= 2'd0;
            rx_cnt    <= 3'd0;
            rx_mem[0] <= 8'd0;
            rx_mem[1] <= 8'd0;
            rx_mem[2] <= 8'd0;
            rx_mem[3] <= 8'd0;
        end else begin
            if (rx_do_push) begin
                rx_mem[rx_wptr] <= rx_push_data;
                rx_wptr <= rx_wptr + 2'd1;
            end
            if (rx_pop) begin
                rx_rptr <= rx_rptr + 2'd1;
            end
            case ({rx_do_push, rx_pop})
                2'b10: rx_cnt <= rx_cnt + 3'd1;
                2'b01: rx_cnt <= rx_cnt - 3'd1;
                default: rx_cnt <= rx_cnt;
            endcase
        end
    end

    // ------------------------------------------------------------------------
    // SPI Master Transfer FSM
    // ------------------------------------------------------------------------
    localparam [1:0] ST_IDLE  = 2'd0;
    localparam [1:0] ST_SHIFT = 2'd1;
    localparam [1:0] ST_DONE  = 2'd2;

    reg [1:0] state;
    reg [7:0] div_cnt;
    reg [3:0] edge_cnt;   // 0..15 half-bit edges for 8 bits
    reg [7:0] tx_shreg;
    reg [7:0] rx_shreg;
    reg       cpol_lat, cpha_lat;

    wire [7:0] div_limit = (clk_div == 8'd0) ? 8'd1 : clk_div;
    assign tx_pop = (state == ST_IDLE) && !tx_empty;
    assign busy   = (state != ST_IDLE);

    // Leading edge: edge_cnt[0] == 0; Trailing edge: edge_cnt[0] == 1
    wire sample_on_edge = (cpha_lat == 1'b0) ? (edge_cnt[0] == 1'b0)
                                             : (edge_cnt[0] == 1'b1);

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n) begin
            state        <= ST_IDLE;
            div_cnt      <= 8'd0;
            edge_cnt     <= 4'd0;
            tx_shreg     <= 8'd0;
            rx_shreg     <= 8'd0;
            cpol_lat     <= 1'b0;
            cpha_lat     <= 1'b0;
            spi_sclk     <= 1'b0;
            spi_mosi     <= 1'b0;
            spi_cs_n     <= 1'b1;
            rx_push      <= 1'b0;
            rx_push_data <= 8'd0;
        end else begin
            rx_push <= 1'b0;

            case (state)
                ST_IDLE: begin
                    spi_sclk <= cpol;
                    spi_cs_n <= 1'b1;
                    if (!tx_empty) begin
                        tx_shreg <= tx_mem[tx_rptr];
                        rx_shreg <= 8'd0;
                        cpol_lat <= cpol;
                        cpha_lat <= cpha;
                        div_cnt  <= 8'd0;
                        edge_cnt <= 4'd0;
                        spi_cs_n <= 1'b0;
                        spi_sclk <= cpol;
                        spi_mosi <= tx_mem[tx_rptr][7];
                        state    <= ST_SHIFT;
                    end
                end

                ST_SHIFT: begin
                    if (div_cnt == div_limit - 8'd1) begin
                        div_cnt  <= 8'd0;
                        spi_sclk <= ~spi_sclk;

                        if (sample_on_edge) begin
                            rx_shreg <= {rx_shreg[6:0], spi_miso};
                        end else begin
                            tx_shreg <= {tx_shreg[6:0], 1'b0};
                            spi_mosi <= tx_shreg[6];
                        end

                        if (edge_cnt == 4'd15) begin
                            rx_push_data <= sample_on_edge ? {rx_shreg[6:0], spi_miso} : rx_shreg;
                            rx_push      <= 1'b1;
                            state        <= ST_DONE;
                        end else begin
                            edge_cnt <= edge_cnt + 4'd1;
                        end
                    end else begin
                        div_cnt <= div_cnt + 8'd1;
                    end
                end

                ST_DONE: begin
                    spi_sclk <= cpol_lat;
                    if (div_cnt == div_limit - 8'd1) begin
                        div_cnt  <= 8'd0;
                        spi_cs_n <= 1'b1;
                        state    <= ST_IDLE;
                    end else begin
                        div_cnt <= div_cnt + 8'd1;
                    end
                end

                default: state <= ST_IDLE;
            endcase
        end
    end

endmodule
