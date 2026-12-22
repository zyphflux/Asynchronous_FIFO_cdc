`timescale 1ns/1ps

module tb_mid_reset;
    logic wclk;
    logic  wrst_n;
    logic  w_en;
    logic [7:0] data_in;
    logic  full;

    logic rclk;
    logic  rrst_n;
    logic  r_en;
    logic [7:0] data_out;
    logic   empty;

    top_asyn_fifo dut (
        .wclk (wclk),
        .wrst_n (wrst_n),
        .w_en (w_en),
        .data_in  (data_in),
        .full (full),
        .rclk (rclk),
        .rrst_n (rrst_n),
        .r_en (r_en),
        .data_out (data_out),
        .empty (empty)
    );

    initial wclk = 1'b0;
    always #5 wclk = ~wclk;

    initial rclk = 1'b0;
    always #8 rclk = ~rclk;

    initial begin
        $monitor("Time %0t | wrst_n=%0b rrst_n=%0b | w_en=%0b data_in=%0d full=%0b || r_en=%0b data_out=%0d empty=%0b",
                 $time, wrst_n, rrst_n, w_en, data_in, full, r_en, data_out, empty);
    end

    initial begin
        wrst_n  = 1'b0;
        rrst_n  = 1'b0;
        w_en = 1'b0;
        r_en = 1'b0;
        data_in = 8'd0;

        #25;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        #10;

        @(negedge wclk); w_en = 1'b1; data_in = 8'd10;
        @(negedge wclk); data_in = 8'd20;
        @(negedge wclk); data_in = 8'd30;
        @(negedge wclk); data_in = 8'd40;
        @(negedge wclk); w_en = 1'b0;

        #30;

        wrst_n = 1'b0;
        rrst_n = 1'b0;
        #30;
        wrst_n = 1'b1;
        rrst_n = 1'b1;
        #20;

        @(negedge wclk); w_en = 1'b1; data_in = 8'd201;
        @(negedge wclk); data_in = 8'd202;
        @(negedge wclk); w_en = 1'b0;

        #60;

        @(negedge rclk); r_en = 1'b1;
        repeat (3) @(negedge rclk);
        r_en = 1'b0;

        #50;
        $finish;
    end
endmodule