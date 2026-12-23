module parametric_enabled_register#(
    parameter WIDTH = 8
    )(
    input wire clk, rst,
    input wire en,
    input wire [WIDTH-1:0] data_in,
    output reg [WIDTH-1:0] data_out
    );

    always @(posedge clk or posedge rst) begin
        if (rst)
            data_out <= {WIDTH{1'b0}};
        else if (en)
            data_out <= data_in;
    end

endmodule
