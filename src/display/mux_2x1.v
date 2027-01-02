module mux_2x1 (
    input  wire in0,
    input  wire in1,
    input  wire sel,
    output reg  data_out
);

    always @(sel, in0, in1) begin
        if (sel == 1'b0)
            data_out = in0;
        else
            data_out = in1;
    end

endmodule
