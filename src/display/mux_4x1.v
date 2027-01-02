module mux_4x1 #(
    parameter WIDTH = 4
)(
    input  wire [WIDTH-1:0] in0,
    input  wire [WIDTH-1:0] in1,
    input  wire [WIDTH-1:0] in2,
    input  wire [WIDTH-1:0] in3,
    input  wire [1:0]       digit_sel,
    output reg  [WIDTH-1:0] data_out
);

    always @(digit_sel or in0 or in1 or in2 or in3) begin
        case (digit_sel)
            2'b00:   data_out = in0;
            2'b01:   data_out = in1;
            2'b10:   data_out = in2;
            2'b11:   data_out = in3;
            default: data_out = {WIDTH{1'b0}};
        endcase
    end

endmodule
