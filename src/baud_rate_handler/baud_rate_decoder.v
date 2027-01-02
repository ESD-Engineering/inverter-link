// Il COUNT massimo si verifica con il baud rate minimo (1200 bps).
// COUNT = f_clock / (16 * baud_rate), considerando un oversampling x16.
// Con f_clock = 100 MHz e baud_rate = 1200:
// COUNT = 100.000.000 / (16 * 1200) = 5208.
// Per rappresentare 5208 sono necessari 13 bit (2^12 < 5208 < 2^13).

module baud_rate_decoder (
    input wire [1:0] baud_rate_sel,

    output reg [15:0] baud_rate,		// Probabilmente sapere il bps specifico non serve
    output reg [12:0] count_limit
);

    always @(baud_rate_sel) begin
        case (baud_rate_sel)
            2'b00: begin
                baud_rate  = 1200;
                count_limit = 5208;
            end

            2'b01: begin
                baud_rate  = 9600;
                count_limit = 651;
            end

            2'b10: begin
                baud_rate  = 19200;
                count_limit = 326;
            end

            2'b11: begin
                baud_rate  = 38400;
                count_limit = 163;
            end

            default: begin
                baud_rate  = 9600;
                count_limit = 651;
            end
        endcase
    end

endmodule