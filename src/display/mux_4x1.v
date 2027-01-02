module mux_4x1 #(
    parameter WIDTH = 4
)(
    input  wire [WIDTH-1:0] in0,
    input  wire [WIDTH-1:0] in1,
    input  wire [WIDTH-1:0] in2,
    input  wire [WIDTH-1:0] in3,
    input  wire [1:0]       digit_sel,
    output wire [WIDTH-1:0] data_out
);

    wire [WIDTH-1:0] stage0_out;
    wire [WIDTH-1:0] stage1_out;

    genvar i;
    generate
        for (i = 0; i < WIDTH; i = i + 1) begin : gen_mux_bit
            mux u_mux_01 (
                .sel (digit_sel[0]),
                .a   (in0[i]),
                .b   (in1[i]),
                .out (stage0_out[i])
            );

            mux u_mux_23 (
                .sel (digit_sel[0]),
                .a   (in2[i]),
                .b   (in3[i]),
                .out (stage1_out[i])
            );

            mux u_mux_final (
                .sel (digit_sel[1]),
                .a   (stage0_out[i]),
                .b   (stage1_out[i]),
                .out (data_out[i])
            );
        end
    endgenerate

endmodule
