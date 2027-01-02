module digit_select_counter #(
    parameter WIDTH = 2
)(
    input  wire             clk,
    input  wire             rst,
    input  wire             refresh_en,
    output reg  [WIDTH-1:0] digit_sel
);

    always @(posedge clk) begin
        if (rst)
            digit_sel <= {WIDTH{1'b0}};
        else if (refresh_en)
            digit_sel <= digit_sel + {{(WIDTH-1){1'b0}}, 1'b1};
    end

endmodule
