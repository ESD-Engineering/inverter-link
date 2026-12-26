// Questo multiplexer è ideato per il caso specifico dell'inverter aurora. 

module mux_8x1_with_parameter(
    input wire [47:0] device_table_word, // parola dalla tabella dei dispositivi.
    input wire [3:0] byte_sel, // segnale che seleziona il byte giusto (viene da un contatore).  
    output reg [7:0] byte_out // byte in uscita 
    );
    
    // Questo non è proprio didattico ma adattato al caso specifico che ci serve. 
    always @(byte_sel, device_table_word)
        case(byte_sel)
            4'd0: byte_out = device_table_word[31:24]; // address.
            4'd1: byte_out = 8'd59; // costante (mesurament request) è il codice comando.
            4'd2: byte_out = device_table_word[7:0]; // sub-cmd variable type. 
            4'd3: byte_out = device_table_word[23:16]; // global.
            
            // I prossimi 4 byte sono costanti.  
            4'd4: byte_out = 8'h00; 
            4'd5: byte_out = 8'h00;
            4'd6: byte_out = 8'h00;
            4'd7: byte_out = 8'h00; 
            default: byte_out = 8'h00;
        endcase
        
endmodule
