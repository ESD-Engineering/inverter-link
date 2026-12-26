// Questo modulo implementa un multiplexer 13x1 specifico per il protocollo sma data1. 

module mux_13x1_with_parameter(
    input wire [47:0] device_table_word, // parola dalla tabella dei dispositivi.
    input wire [3:0] byte_sel, // segnale che seleziona il byte giusto (viene da un contatore).  
    output reg [7:0] byte_out // byte in uscita 
    );
    
    always @(byte_sel, device_table_word)
        case(byte_sel)
            4'd0: byte_out = 8'h68; // byte di start. 
            4'd1: byte_out = 8'd3; // numero di user byte data (costante)
            4'd2: byte_out = 8'd3; // numero di user byte data (costante)
            4'd3: byte_out = 8'h68; // byte di start (ripetuto)
            4'd4: byte_out = 8'h01; // source address lo (costante)
            4'd5: byte_out = 8'h00; // source address hi (costnte)
            4'd6: byte_out = device_table_word[31:24]; // destination address lo
            4'd7: byte_out = device_table_word[23:16]; // destination address hi
            4'd8: byte_out = 8'h00; // CTRL costante
            4'd9: byte_out = 8'h00; // PktCnt costante
            4'd10: byte_out = 8'h0b; // Cmd_get_data costante.
            4'd11: byte_out = 8'h01; // channel type (analog, costante)
            4'd12: byte_out = 8'h09; // channel type hi (costante)
            4'd13: byte_out = device_table_word[7:0]; // channel index. 
            default: byte_out = 8'd0; // valore di default per non istanziare il latch (spero di non beccarlo mai)
         endcase
          
endmodule
