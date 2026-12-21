module top_asyn_fifo(
    input  logic       wclk,
    input  logic       wrst_n,
    input  logic       w_en,
    input  logic [7:0] data_in,
    output logic       full,

    input  logic       rclk,
    input  logic       rrst_n,
    input  logic       r_en,
    output logic [7:0] data_out,
    output logic       empty
);
logic [3:0] b_wptr, b_rptr;
logic [3:0] g_wptr, g_rptr;
logic [3:0] g_wptr_synch, g_rptr_synch;

synch_2ff Rflipflop(
    .clk(rclk),
    .rst_n(rrst_n),
    .d_in(g_wptr),
    .d_out(g_wptr_synch)

);

synch_2ff Wflipflop(
    .clk(wclk),
    .rst_n(wrst_n),
    .d_in(g_rptr),
    .d_out(g_rptr_synch)

);

write_ptr w_handler(
    .wclk(wclk),
    .wrst_n(wrst_n),
    .w_en(w_en),
    .g_rptr_synch(g_rptr_synch),
    .g_wptr(g_wptr),
    .b_wptr(b_wptr),
    .full (full)
);


read_ptr r_handler(
    .rclk(rclk),
    .rrst_n(rrst_n),
    .r_en(r_en),
    .g_wptr_synch(g_wptr_synch),
    .g_rptr(g_rptr),
    .b_rptr(b_rptr),
    .empty(empty)
);

mem_fifo memory (
    .wclk(wclk),
    .w_en(w_en),
    .full(full),
    .b_wptr(b_wptr),
    .data_in(data_in),
    .rclk(rclk),
    .r_en(r_en),
    .empty(empty),
    .b_rptr(b_rptr),
    .data_out(data_out)
    );

endmodule