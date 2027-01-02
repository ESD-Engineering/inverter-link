module anode_decoder_2to4 (
    input  wire [1:0] digit_sel,
    output reg  [3:0] an
);

    always @(digit_sel) begin
        case (digit_sel)
            2'b00:   an = 4'b1110; // an[0] attivo basso
            2'b01:   an = 4'b1101; // an[1] attivo basso
            2'b10:   an = 4'b1011; // an[2] attivo basso
            2'b11:   an = 4'b0111; // an[3] attivo basso
            default: an = 4'b1111; // tutti spenti
        endcase
    end

endmodule
