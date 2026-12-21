`timescale 1ns/1ps

module tb_spi_master;
    reg        clk = 1'b0;
    reg        rst_n = 1'b0;
    reg  [7:0] clk_div = 8'd2;
    reg        cpol = 1'b0;
    reg        cpha = 1'b0;
    reg        tx_wr_en = 1'b0;
    reg  [7:0] tx_wr_data = 8'd0;
    wire       tx_full, tx_empty;
    reg        rx_rd_en = 1'b0;
    wire [7:0] rx_rd_data;
    wire       rx_full, rx_empty;
    wire       busy;
    wire       spi_sclk, spi_mosi, spi_cs_n;

    // Loopback MOSI -> MISO
    spi_master dut (
        .clk        (clk),
        .rst_n      (rst_n),
        .clk_div    (clk_div),
        .cpol       (cpol),
        .cpha       (cpha),
        .tx_wr_en   (tx_wr_en),
        .tx_wr_data (tx_wr_data),
        .tx_full    (tx_full),
        .tx_empty   (tx_empty),
        .rx_rd_en   (rx_rd_en),
        .rx_rd_data (rx_rd_data),
        .rx_full    (rx_full),
        .rx_empty   (rx_empty),
        .busy       (busy),
        .spi_sclk   (spi_sclk),
        .spi_mosi   (spi_mosi),
        .spi_miso   (spi_mosi),
        .spi_cs_n   (spi_cs_n)
    );

    always #5 clk = ~clk;

    reg [7:0] exp_bytes [0:3];
    integer i, errors;

    initial begin
        errors = 0;
        exp_bytes[0] = 8'hA5;
        exp_bytes[1] = 8'h3C;
        exp_bytes[2] = 8'hF0;
        exp_bytes[3] = 8'h5A;

        rst_n = 1'b0;
        repeat (4) @(posedge clk);
        rst_n = 1'b1;

        // Push 4 bytes into TX FIFO
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk);
            tx_wr_en   = 1'b1;
            tx_wr_data = exp_bytes[i];
            @(posedge clk);
        end
        @(negedge clk);
        tx_wr_en = 1'b0;

        // Wait until all 4 bytes finish shifting
        wait (!busy && tx_empty && rx_full);
        repeat (2) @(posedge clk);

        // Read back and verify
        for (i = 0; i < 4; i = i + 1) begin
            @(negedge clk);
            if (rx_rd_data !== exp_bytes[i]) begin
                $display("FAIL byte[%0d]: got 0x%02h, expected 0x%02h", i, rx_rd_data, exp_bytes[i]);
                errors = errors + 1;
            end
            rx_rd_en = 1'b1;
            @(posedge clk);
        end
        @(negedge clk);
        rx_rd_en = 1'b0;

        if (errors == 0)
            $display("PASS: all 4 SPI loopback bytes matched.");
        else
            $display("FAIL: %0d errors.", errors);
        $finish;
    end
endmodule
