`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12/12/2026 05:40:10 PM
// Design Name: 
// Module Name: checkSum
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


`timescale 1ns / 1ps

module checksum(
    input  wire       clk, rst, clear, data_valid,
    input  wire [7:0] data_in,
    output reg  [7:0] checksum_out, 
    output wire       valid_out
);

    // clear azzera l'accumulatore all'inizio di un nuovo frame
    // data_valid  è un impulso di 1 ciclo quando data_in è valido
    // data_in è il byte corrente da sommare
    // checksum_out è il checksum calcolato (pronto in TX o per confronto)
    // valid_out è Acknowledge/validità: alto 1 ciclo dopo l'aggiornamento

    always @(posedge clk or posedge rst) begin
        if (rst) begin
            checksum_out <= 8'h00;
            valid_out    <= 1'b0;
        end else if (clear) begin
            checksum_out <= 8'h00;
            valid_out    <= 1'b0;
        end else if (data_valid) begin
            checksum_out <= checksum_out + data_in;
            valid_out    <= 1'b1; // Conferma che checksum_out è aggiornato
        end else begin
            valid_out    <= 1'b0;
        end
    end

endmodule
