`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 12.12.2026 19:57:15
// Design Name: 
// Module Name: check_and_shift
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


module check_and_shift(
    input wire [15:0] crc_in, poly, // crc di cui dobbiamo controllare il bit meno significativo e fare lo shift e polinomio
    input wire en_shift, finish, invert_out, // segnali di controllo.
    output wire valid, 
    output wire [15:0] crc_out, 
    output reg [15:0] crc_reg 
    );
    
    // Questa circuiteria deve semplicemente ricevere un segnale da 16 bit, controllarne il bit meno significativo
    // e fare le operazioni richieste dall'algoritmo. ù
     
    
    always @(crc_in, en_shift)
        // Controlliamo se possiamo fare lo shift. 
        if(en_shift == 1'b0) crc_reg = crc_in; 
        
        // Se possiamo fare lo shift...
        else begin
            // ... controlliamo il bit meno significativo di crc_reg. 
            if(crc_in[0] == 1'b1) crc_reg = ({1'b0, crc_in[15:1]}) ^ poly;
            else crc_reg = {1'b0, crc_in[15:1]};
        end 
    
    // Assegnamo le uscite rimanenti. 
    assign crc_out = invert_out == 1'b1 ? ~crc_reg : crc_reg;  // Queste due sono sempre uguali, in quanto questo segnale viene considerato valido solo se valid è alto. 
    assign valid = finish==1'b1 ? 1'b1 : 1'b0; 
            
endmodule
