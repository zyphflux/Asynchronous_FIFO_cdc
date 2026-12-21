module synch_2ff(
    input logic clk,
    input logic rst_n,
    input logic[3:0] d_in,
    output logic[3:0] d_out
);
logic [3:0] ff1;
always @(posedge clk or negedge rst_n)
begin
    if(!rst_n)begin
        ff1<=4'b0000;
        d_out<=4'b0000;
    end
    else begin
        ff1<=d_in;
        d_out<=ff1;
    end
end
endmodule
