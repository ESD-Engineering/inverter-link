module display_controller #(
    parameter REFRESH_MAX_COUNT = 100_000 - 1 // 1 ms per digit at 100 MHz
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [1:0]  display_mode, // 00: ----, 01: InXX, 10: measure, 11: value
    input  wire [3:0]  inverter_id,  // Inverter ID (0..15)
    input  wire [2:0]  measure_id,   // Measure ID (0..7)
    input  wire [31:0] data_value,   // Already sampled value (500 ms)
    input  wire [1:0]  data_type,    // 00: unsigned, 01: signed, 10: float32
    output wire [3:0]  an,           // Active-low anodes [3:0]
    output wire [6:0]  seg,          // Active-low segments {ca..cg}
    output wire        dp            // Active-low decimal point
);

    // -------------------------------------------------------------------------
    // Character codes (matching seven_seg_decoder 5-bit mapping)
    // -------------------------------------------------------------------------
    localparam [4:0] CHAR_DASH  = 5'h10; // -
    localparam [4:0] CHAR_I     = 5'h11; // I
    localparam [4:0] CHAR_N     = 5'h12; // n
    localparam [4:0] CHAR_P     = 5'h13; // P
    localparam [4:0] CHAR_O     = 5'h14; // o
    localparam [4:0] CHAR_U     = 5'h15; // u
    localparam [4:0] CHAR_T     = 5'h16; // t
    localparam [4:0] CHAR_E     = 5'h0E; // E (overflow / error)
    localparam [4:0] CHAR_BLANK = 5'h1F; // all segments off

    // -------------------------------------------------------------------------
    // 1. Numeric conversion: 32-bit (uint32 / int32 / float32) -> BCD + dp
    //    dp_digit: 3 = AN3 (X.XXX), 2 = AN2 (XX.XX), 1 = AN1 (XXX.X), 4 = none
    // -------------------------------------------------------------------------
    reg [13:0] val_to_bcd;
    reg [2:0]  dp_digit;
    reg        is_negative;
    reg        overflow;

    // IEEE-754 float32 fields
    wire        fp_sign = data_value[31];
    wire [7:0]  fp_exp  = data_value[30:23];
    wire [22:0] fp_mant = data_value[22:0];

    // Signed integer absolute value
    wire signed [31:0] signed_val = $signed(data_value);
    wire        [31:0] abs_signed = signed_val[31] ? (~data_value + 32'd1) : data_value;

    reg signed [8:0]  unbiased_exp;
    reg        [47:0] shifted_mant;
    reg        [33:0] scaled_val;

    always @(data_type or data_value or abs_signed or fp_sign or fp_exp or fp_mant) begin
        val_to_bcd   = 14'd0;
        dp_digit     = 3'd4;
        is_negative  = 1'b0;
        overflow     = 1'b0;
        unbiased_exp = 9'sd0;
        shifted_mant = 48'd0;
        scaled_val   = 34'd0;

        case (data_type)
            // --- 00: Unsigned 32-bit integer (0 .. 9999) ---
            2'b00: begin
                if (data_value > 32'd9999)
                    overflow = 1'b1;
                else
                    val_to_bcd = data_value[13:0];
            end

            // --- 01: Signed 32-bit integer (-999 .. 9999) ---
            2'b01: begin
                is_negative = data_value[31];
                if (is_negative) begin
                    if (abs_signed > 32'd999)
                        overflow = 1'b1;
                    else
                        val_to_bcd = abs_signed[13:0];
                end else begin
                    if (data_value > 32'd9999)
                        overflow = 1'b1;
                    else
                        val_to_bcd = data_value[13:0];
                end
            end

            // --- 10: IEEE-754 Float32 with auto-ranging ---
            2'b10: begin
                is_negative = fp_sign;
                if (fp_exp == 8'd0) begin
                    // Zero or denormalized -> 0.000
                    val_to_bcd = 14'd0;
                    dp_digit   = 3'd3;
                end else if (fp_exp == 8'hFF) begin
                    // NaN or Inf
                    overflow = 1'b1;
                end else begin
                    unbiased_exp = $signed({1'b0, fp_exp}) - 9'sd127;

                    if (unbiased_exp > 9'sd13) begin
                        overflow = 1'b1;
                    end else if (unbiased_exp < -9'sd10) begin
                        val_to_bcd = 14'd0;
                        dp_digit   = 3'd3;
                    end else begin
                        if (unbiased_exp >= -9'sd1)
                            shifted_mant = {24'd0, 1'b1, fp_mant} << (unbiased_exp + 9'sd1);
                        else
                            shifted_mant = {24'd0, 1'b1, fp_mant} >> (-9'sd1 - unbiased_exp);

                        if (is_negative) begin
                            // Negative float uses AN3 for '-' -> range -999 .. -0.01
                            if (shifted_mant[47:24] >= 24'd1000) begin
                                overflow = 1'b1;
                            end else if (shifted_mant[47:24] >= 24'd100) begin
                                val_to_bcd = shifted_mant[37:24];
                                dp_digit   = 3'd4;
                            end else if (shifted_mant[47:24] >= 24'd10) begin
                                scaled_val = (shifted_mant[30:0] * 34'd10) >> 24;
                                val_to_bcd = scaled_val[13:0];
                                dp_digit   = 3'd1;
                            end else begin
                                scaled_val = (shifted_mant[27:0] * 34'd100) >> 24;
                                val_to_bcd = scaled_val[13:0];
                                dp_digit   = 3'd2;
                            end
                        end else begin
                            // Positive float -> range 0.000 .. 9999
                            if (shifted_mant[47:24] >= 24'd10000) begin
                                overflow = 1'b1;
                            end else if (shifted_mant[47:24] >= 24'd1000) begin
                                val_to_bcd = shifted_mant[37:24];
                                dp_digit   = 3'd4;
                            end else if (shifted_mant[47:24] >= 24'd100) begin
                                scaled_val = (shifted_mant[33:0] * 34'd10) >> 24;
                                val_to_bcd = scaled_val[13:0];
                                dp_digit   = 3'd1;
                            end else if (shifted_mant[47:24] >= 24'd10) begin
                                scaled_val = (shifted_mant[30:0] * 34'd100) >> 24;
                                val_to_bcd = scaled_val[13:0];
                                dp_digit   = 3'd2;
                            end else begin
                                scaled_val = (shifted_mant[27:0] * 34'd1000) >> 24;
                                val_to_bcd = scaled_val[13:0];
                                dp_digit   = 3'd3;
                            end
                        end
                    end
                end
            end

            default: begin
                overflow = 1'b1;
            end
        endcase
    end

    // -------------------------------------------------------------------------
    // 2. BCD digit extraction
    // -------------------------------------------------------------------------
    wire [4:0] num_d3 = overflow ? CHAR_E : (is_negative ? CHAR_DASH : {1'b0, (val_to_bcd / 14'd1000) % 14'd10});
    wire [4:0] num_d2 = overflow ? CHAR_E : {1'b0, (val_to_bcd / 14'd100) % 14'd10};
    wire [4:0] num_d1 = overflow ? CHAR_E : {1'b0, (val_to_bcd / 14'd10)  % 14'd10};
    wire [4:0] num_d0 = overflow ? CHAR_E : {1'b0, (val_to_bcd % 14'd10)};

    // Inverter ID digits (decimal 00..15)
    wire [4:0] inv_tens = {1'b0, (inverter_id / 4'd10)};
    wire [4:0] inv_ones = {1'b0, (inverter_id % 4'd10)};

    // -------------------------------------------------------------------------
    // 3. Display mode multiplexer (00: ----, 01: InXX, 10: measure, 11: value)
    // -------------------------------------------------------------------------
    reg [4:0] char_d3, char_d2, char_d1, char_d0;

    always @(display_mode or inv_tens or inv_ones or measure_id or
             num_d3 or num_d2 or num_d1 or num_d0) begin
        case (display_mode)
            2'b00: begin
                // ---- (invalid or no switch selected)
                char_d3 = CHAR_DASH;
                char_d2 = CHAR_DASH;
                char_d1 = CHAR_DASH;
                char_d0 = CHAR_DASH;
            end

            2'b01: begin
                // InXX (inverter ID)
                char_d3 = CHAR_I;
                char_d2 = CHAR_N;
                char_d1 = inv_tens;
                char_d0 = inv_ones;
            end

            2'b10: begin
                // Measure name (placeholder mapping: update once confirmed with Gabriele)
                case (measure_id)
                    3'b000: begin char_d3 = CHAR_P; char_d2 = CHAR_O; char_d1 = CHAR_U; char_d0 = CHAR_T; end // Pout
                    default: begin char_d3 = CHAR_DASH; char_d2 = CHAR_DASH; char_d1 = CHAR_DASH; char_d0 = CHAR_DASH; end
                endcase
            end

            2'b11: begin
                // Numeric data value
                char_d3 = num_d3;
                char_d2 = num_d2;
                char_d1 = num_d1;
                char_d0 = num_d0;
            end

            default: begin
                char_d3 = CHAR_BLANK;
                char_d2 = CHAR_BLANK;
                char_d1 = CHAR_BLANK;
                char_d0 = CHAR_BLANK;
            end
        endcase
    end

    // -------------------------------------------------------------------------
    // 4. 7-segment multiplexing & physical drive
    // -------------------------------------------------------------------------
    wire       refresh_en;
    wire [1:0] digit_sel;
    wire [4:0] selected_char;

    refresh_tick_gen #(
        .MAX_COUNT (REFRESH_MAX_COUNT)
    ) u_refresh_tick_gen (
        .clk        (clk),
        .rst        (rst),
        .refresh_en (refresh_en)
    );

    digit_select_counter #(
        .WIDTH (2)
    ) u_digit_select_counter (
        .clk        (clk),
        .rst        (rst),
        .refresh_en (refresh_en),
        .digit_sel  (digit_sel)
    );

    mux_4x1 #(
        .WIDTH (5)
    ) u_char_mux (
        .in0       (char_d0),
        .in1       (char_d1),
        .in2       (char_d2),
        .in3       (char_d3),
        .digit_sel (digit_sel),
        .data_out  (selected_char)
    );

    anode_decoder_2to4 u_anode_decoder (
        .digit_sel (digit_sel),
        .an        (an)
    );

    seven_seg_decoder u_seven_seg_decoder (
        .char_code (selected_char),
        .seg       (seg)
    );

    // Decimal point active only in numeric value mode without overflow
    assign dp = (display_mode == 2'b11 && !overflow && ({1'b0, digit_sel} == dp_digit)) ? 1'b0 : 1'b1;

endmodule
