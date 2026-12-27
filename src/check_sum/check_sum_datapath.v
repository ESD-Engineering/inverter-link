module checksum(
    input  wire       clk,
    input  wire       rst,
    input  wire       clear,        // Reset sincrono del calcolo (inizio frame)
    input  wire       data_valid,   // Nuovo byte valido da sommare
    input  wire       last_word,     // Arrivo dellultima parola per aggiornare checksum ed inviarlo
    input  wire [7:0] data_in,      // Byte corrente

    output wire [15:0] checksum_out, // Somma accumulata modulo 256
    output wire       valid_out     // Acknowledge/validità: alto 1 ciclo dopo l'aggiornamento
);

    // Registri interni di stato
    reg [15:0] checksum_reg;
    reg       valid_reg;

    // Segnali combinatori per il calcolo dello stato futuro
    reg [15:0] checksum_next;
    reg       valid_next;


    always @(posedge clk or posedge rst) begin
        if (rst) begin
            checksum_reg <= 16'h00;
            valid_reg    <= 1'b0;
        end else begin
            checksum_reg <= checksum_next;
            valid_reg    <= valid_next;
        end
    end


    always @(clear or data_valid or data_in or checksum_reg) begin
        if (clear) begin
            checksum_next = 16'h0000;
            valid_next    = 1'b0;
        end else if (data_valid) begin
            checksum_next = checksum_reg + data_in;
            valid_next    = 1'b1;
        end else begin
            checksum_next = checksum_reg;
            valid_next    = 1'b0;
        end
    end


    assign checksum_out = checksum_reg;
    assign valid_out    = valid_reg;

endmodule
