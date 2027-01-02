module refresh_tick_gen #(
    parameter MAX_COUNT = 100_000 - 1 // 1 ms tick at 100 MHz (1 kHz refresh)
)(
    input  wire clk,
    input  wire rst,
    output reg  refresh_en
);

    localparam CNT_WIDTH = $clog2(MAX_COUNT + 1);
    reg [CNT_WIDTH-1:0] count;

    always @(posedge clk) begin
        if (rst) begin
            count      <= {CNT_WIDTH{1'b0}};
            refresh_en <= 1'b0;
        end else if (count == MAX_COUNT) begin
            count      <= {CNT_WIDTH{1'b0}};
            refresh_en <= 1'b1; // 1-cycle pulse every MAX_COUNT + 1 clk cycles
        end else begin
            count      <= count + {{(CNT_WIDTH-1){1'b0}}, 1'b1};
            refresh_en <= 1'b0;
        end
    end

endmodule
