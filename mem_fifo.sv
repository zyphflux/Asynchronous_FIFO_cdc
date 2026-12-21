module mem_fifo(
    input logic wclk,
    input logic w_en,
    input logic full,
    input logic [3:0] b_wptr,
    input logic [7:0] data_in,

    input logic rclk,
    input logic r_en,
    input logic empty,
    input logic [3:0] b_rptr,
    output logic [7:0] data_out

);

logic [7:0] mem [0:7];
always @(posedge wclk) begin
        if (w_en && !full) begin
            mem[b_wptr[2:0]] <= data_in;
        end
    end

always @(posedge rclk) begin
    if(r_en && !empty)
    data_out<=mem[b_rptr[2:0]];

end
endmodule
