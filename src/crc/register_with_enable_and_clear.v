`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 23.10.2026 18:32:43
// Design Name: 
// Module Name: registro_parametrico_enable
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


// Per creare un registro parametrico con enable, utilzziamo la stessa
// logica del flip flop con enable, quindi con strategia procedurale, 
// e la applichiamo a segnali multibit. 

module register_with_enable_and_clear #(parameter n_bit = 16)(
    // Gli ingressi sono gli stessi del flip flop D classico
    // con solo un segnale di enable (E) in più. 
    input wire [(n_bit-1):0] D,  
    input wire clk, rst, E, clear,
    
    // In uscita abbiamo sempre Q.
    output reg [(n_bit-1):0] Q
    );
    
     always @ (posedge clk, posedge rst)
        begin
            // Se reset è alto, in uscita mettiamo zero. 
            if(rst == 1'b1)
                Q <= {n_bit{1'b0}}; 
            
            else if (clear == 1'b1)
                Q <=  {n_bit{1'hf}}; 
            
            // Se l'enable è a 1, possiamo aggiornare il dato. 
            else if(E == 1'b1)
                Q <= D;  
        end
endmodule
