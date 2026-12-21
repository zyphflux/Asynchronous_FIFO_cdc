        module write_ptr(
            input logic wclk,
            input  logic wrst_n,
            input  logic w_en,
            input logic[3:0] g_rptr_synch,
            output logic[3:0] g_wptr,
            output logic[3:0] b_wptr,
            output logic full
        );
        logic [3:0] next_g_wptr;
        logic [3:0] next_b_wptr;

        // we add 1 here
        assign next_b_wptr= b_wptr + (w_en && !full);
        // we convert binary to grey
        assign next_g_wptr= next_b_wptr^(next_b_wptr>>1);
        // in gray code we check if two number are 8bit apart when first two bit are opposite and last two are same
        assign full= (g_wptr == {~g_rptr_synch[3:2], g_rptr_synch[1:0]});

        // updating pointers
        always @(posedge wclk or negedge wrst_n) 
        begin
            if(!wrst_n) begin
                b_wptr <= 4'b0000;
                g_wptr <= 4'b0000;
            end
            else begin
                b_wptr <= next_b_wptr;
                g_wptr <= next_g_wptr;
            end

        end
        endmodule
