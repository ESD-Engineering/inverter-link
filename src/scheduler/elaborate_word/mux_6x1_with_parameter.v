// Questo modulo implementa un multiplexer 6x1, specifico 
// per il protocollo modbus. 

module mux_6x1_with_parameter(
    input wire [47:0] device_table_word, // parola dalla tabella dei dispositivi.
    input wire [3:0] byte_sel, // segnale che seleziona il byte giusto (viene da un contatore).  
    output reg [7:0] byte_out // byte in uscita 
    );
    
    // Questo non è un mux propriamente didattico, ma viene riadattato per il nostro problema.
    always @(byte_sel, device_table_word)
        case(byte_sel)
            4'd0: byte_out = device_table_word[31:24]; // slave address
            4'd1: byte_out = device_table_word[23:16]; // function code
            4'd2: byte_out = device_table_word[15:8]; // starting address (hi)
            4'd3: byte_out = device_table_word[7:0]; // starting address (lo)
            4'd4: byte_out = 8'd0; // quantity of registers (hi)
            4'd5: byte_out = {6'd0, device_table_word[43:42]} + 8'd1; // quantity of register (lo)
            default: byte_out = 8'd0; // caso di default per non istanziare il latch. 
         endcase  
endmodule
