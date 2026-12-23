module indirizzamento_segnale_display #(
    parameter SAMPLE_MAX = 50_000_000 - 1  // Aggiornamento ogni 0.5 s a 100 MHz
)(
    input  wire        clk,
    input  wire        rst,
    input  wire [31:0] data_in,     // Dato a 32 bit dalla memoria
    input  wire        is_float,    // 1 = IEEE-754 float32 (es. Aurora), 0 = uint32
    input  wire        enable,      // SW[15]: 1 = display acceso, 0 = spento
    
    output wire        an0, an1, an2, an3,
    output wire        ca, cb, cc, cd, ce, cf, cg,
    output wire        dp           // Catodo punto decimale 
);

    // -------------------------------------------------------------------------
    // 1. Campionamento del dato ogni 0.5 secondi
    // -------------------------------------------------------------------------
    reg [25:0] sample_cnt;
    reg [31:0] data_sampled;
    reg        is_float_sampled;

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            sample_cnt       <= 26'd0;
            data_sampled     <= 32'd0;
            is_float_sampled <= 1'b0;
        end else if (sample_cnt == SAMPLE_MAX) begin
            data_sampled     <= data_in;
            is_float_sampled <= is_float;
            sample_cnt       <= 26'd0;
        end else begin
            sample_cnt       <= sample_cnt + 26'd1;
        end
    end

    // -------------------------------------------------------------------------
    // 2. Conversione 32-bit (Uint32 o Float32) -> Intero 0..9999 + posizione punto
    //    dp_digit: 3 = punto su AN3 (X.XXX), 2 = AN2 (XX.XX), 1 = AN1 (XXX.X), 4 = nessuno
    // -------------------------------------------------------------------------
    reg [13:0] val_to_bcd;
    reg [2:0]  dp_digit;
    reg        overflow;

    // Campi IEEE-754
    wire        fp_sign = data_sampled[31];
    wire [7:0]  fp_exp  = data_sampled[30:23];
    wire [22:0] fp_mant = data_sampled[22:0];

    // Variabili interne combinatorie
    reg signed [8:0]  unbiased_exp;
    reg        [47:0] shifted_mant;
    reg        [33:0] scaled_val;

    // Sensitivity list esplicita al posto di @(*)
    always @(is_float_sampled or data_sampled or fp_sign or fp_exp or fp_mant) begin
        val_to_bcd   = 14'd0;
        dp_digit     = 3'd4; // Nessun punto acceso
        overflow     = 1'b0;
        unbiased_exp = 9'sd0;
        shifted_mant = 48'd0;
        scaled_val   = 34'd0;

        if (!is_float_sampled) begin
            // --- CASO A: INTERO A 32 BIT (es. Modbus / SMA) ---
            if (data_sampled > 32'd9999) begin
                overflow   = 1'b1;
                val_to_bcd = 14'd0;
            end else begin
                val_to_bcd = data_sampled[13:0];
                dp_digit   = 3'd4;
            end
        end else begin
            // --- CASO B: FLOAT IEEE-754 A 32 BIT (es. Aurora) ---
            if (fp_exp == 8'd0) begin
                // Zero o denormalizzato -> mostra 0.000
                val_to_bcd = 14'd0;
                dp_digit   = 3'd3;
            end else if (fp_exp == 8'hFF || fp_sign == 1'b1) begin
                // NaN, Infinito o negativo -> errore/fuori range
                overflow   = 1'b1;
            end else begin
                unbiased_exp = $signed({1'b0, fp_exp}) - 9'sd127;

                if (unbiased_exp > 9'sd13) begin
                    // >= 16384 -> sicuramente > 9999
                    overflow = 1'b1;
                end else if (unbiased_exp < -9'sd10) begin
                    // < 0.001 -> approssimabile a 0.000
                    val_to_bcd = 14'd0;
                    dp_digit   = 3'd3;
                end else begin
                    // Allinea {1'b1, mantissa} in formato Q24.24
                    if (unbiased_exp >= -9'sd1)
                        shifted_mant = {24'd0, 1'b1, fp_mant} << (unbiased_exp + 9'sd1);
                    else
                        shifted_mant = {24'd0, 1'b1, fp_mant} >> (-9'sd1 - unbiased_exp);

                    // Auto-ranging per massimizzare le 4 cifre significative sul display
                    if (shifted_mant[47:24] >= 24'd10000) begin
                        overflow = 1'b1;
                    end else if (shifted_mant[47:24] >= 24'd1000) begin
                        // Intervallo [1000 .. 9999] -> XXXX
                        val_to_bcd = shifted_mant[37:24];
                        dp_digit   = 3'd4;
                    end else if (shifted_mant[47:24] >= 24'd100) begin
                        // Intervallo [100.0 .. 999.9] -> XXX.X
                        scaled_val = (shifted_mant[33:0] * 34'd10) >> 24;
                        val_to_bcd = scaled_val[13:0];
                        dp_digit   = 3'd1; // Punto su AN1
                    end else if (shifted_mant[47:24] >= 24'd10) begin
                        // Intervallo [10.00 .. 99.99] -> XX.XX
                        scaled_val = (shifted_mant[30:0] * 34'd100) >> 24;
                        val_to_bcd = scaled_val[13:0];
                        dp_digit   = 3'd2; // Punto su AN2
                    end else begin
                        // Intervallo [0.000 .. 9.999] -> X.XXX
                        scaled_val = (shifted_mant[27:0] * 34'd1000) >> 24;
                        val_to_bcd = scaled_val[13:0];
                        dp_digit   = 3'd3; // Punto su AN3
                    end
                end
            end
        end
    end

    // -------------------------------------------------------------------------
    // 3. Estrazione delle 4 cifre decimali (BCD) da val_to_bcd (0..9999)
    // -------------------------------------------------------------------------
    wire [3:0] d3 = overflow ? 4'hE : (val_to_bcd / 14'd1000) % 14'd10;
    wire [3:0] d2 = overflow ? 4'hE : (val_to_bcd / 14'd100)  % 14'd10;
    wire [3:0] d1 = overflow ? 4'hE : (val_to_bcd / 14'd10)   % 14'd10;
    wire [3:0] d0 = overflow ? 4'hE : (val_to_bcd % 14'd10);

    // -------------------------------------------------------------------------
    // 4. Pilotaggio Display a 7 segmenti + Punto Decimale (DP)
    // -------------------------------------------------------------------------
    wire refresh;
    wire [1:0] s;
    wire [3:0] exitMux;
    wire an0_int, an1_int, an2_int, an3_int;

    countRefresh #(.MAX_COUNT(100000 - 1)) CR (
        .CLK(clk),
        .RST(rst),
        .REFRESH(refresh)
    );

    count C (
        .ref(refresh),
        .cl(clk),
        .rs(rst),
        .sel(s)
    );

    mux_4x1 M (
        .s0(d0),
        .s1(d1),
        .s2(d2),
        .s3(d3),
        .selIN(s),
        .uscMux(exitMux)
    );

    anodeDecoder2_4 A (
        .s1(s[1]),
        .s2(s[0]),
        .AN0(an0_int),
        .AN1(an1_int),
        .AN2(an2_int),
        .AN3(an3_int)
    );

    assign an0 = enable ? an0_int : 1'b1;
    assign an1 = enable ? an1_int : 1'b1;
    assign an2 = enable ? an2_int : 1'b1;
    assign an3 = enable ? an3_int : 1'b1;

    assign dp = (!overflow && enable && ({1'b0, s} == dp_digit)) ? 1'b0 : 1'b1;

    driver D (
        .in(exitMux),
        .CA(ca),
        .CB(cb),
        .CC(cc),
        .CD(cd),
        .CE(ce),
        .CF(cf),
        .CG(cg)
    );

endmodule

