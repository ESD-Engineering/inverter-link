module seven_seg_decoder (
    input  wire [4:0] char_code,
    output reg  [6:0] seg // {ca, cb, cc, cd, ce, cf, cg}, active low
);

    always @(char_code) begin
        case (char_code)
            // Digits 0..9
            5'h00: seg = 7'b000_0001; // 0
            5'h01: seg = 7'b100_1111; // 1
            5'h02: seg = 7'b001_0010; // 2
            5'h03: seg = 7'b000_0110; // 3
            5'h04: seg = 7'b100_1100; // 4
            5'h05: seg = 7'b010_0100; // 5
            5'h06: seg = 7'b010_0000; // 6
            5'h07: seg = 7'b000_1111; // 7
            5'h08: seg = 7'b000_0000; // 8
            5'h09: seg = 7'b000_0100; // 9

            // Hex letters A..F
            5'h0A: seg = 7'b000_1000; // A
            5'h0B: seg = 7'b110_0000; // b
            5'h0C: seg = 7'b011_0001; // C
            5'h0D: seg = 7'b100_0010; // d
            5'h0E: seg = 7'b011_0000; // E
            5'h0F: seg = 7'b011_1000; // F

            // Special symbols & letters for display modes
            5'h10: seg = 7'b111_1110; // - (dash / minus)
            5'h11: seg = 7'b100_1111; // I
            5'h12: seg = 7'b110_1010; // n
            5'h13: seg = 7'b001_1000; // P
            5'h14: seg = 7'b110_0010; // o
            5'h15: seg = 7'b110_0011; // u
            5'h16: seg = 7'b111_0000; // t

            default: seg = 7'b111_1111; // blank (all off)
        endcase
    end

endmodule
