// Questo modulo viene aggiunto solo per una questione di leggibilità.
// Deve semplicemente ricevere in ingresso un segnale da 8 bit e restituirlo 
// a 16 bit con gli 8 bit più significativi a zero. 
module double_data_lenght(
    input wire [7:0] data_in, 
    output wire [15:0] data_out
    );
    
    assign data_out = {8'd0, data_in}; 
    
endmodule
