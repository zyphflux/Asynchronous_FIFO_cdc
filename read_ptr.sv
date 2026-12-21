module read_ptr(
        input logic rclk,
        input logic rrst_n,
        input logic r_en,
        input logic[3:0] g_wptr_synch,
        output logic[3:0] g_rptr,
        output logic[3:0] b_rptr,
        output logic empty
    );
    logic [3:0] next_g_rptr;
    logic [3:0] next_b_rptr;

    // we add 1 here
    assign next_b_rptr = b_rptr + (r_en && !empty);
    // we convert binary to grey
    assign next_g_rptr = next_b_rptr^ (next_b_rptr >> 1);
    
    // empty when all 4 gray bits match
    assign empty = (g_rptr == g_wptr_synch);

    // updating pointers
    always @(posedge rclk or negedge rrst_n)
    begin
        if(!rrst_n) begin
            b_rptr <= 4'b0000;
            g_rptr <= 4'b0000;
        end
        else begin
            b_rptr<= next_b_rptr;
            g_rptr <=next_g_rptr;
        end

    end
    endmodule