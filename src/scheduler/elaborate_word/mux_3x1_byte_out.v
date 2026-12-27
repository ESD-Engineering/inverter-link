// Questo modulo implementa un multiplexer 3x1. 
// Serve semplicemente a secgliere quale dei byte dobbiamo considerare
// validi per la trasmissione in base al segnale di selezione protocol_id. 

module mux_3x1_byte_out(
    input wire [7:0] byte_modbus, byte_aurora, byte_sma,
    input wire [1:0] protocol_id,  
    output reg [7:0] byte_out
    );
    
    always @(protocol_id, byte_modbus, byte_aurora, byte_sma)
        case(protocol_id)
            2'b00 : byte_out = 8'bx; // fine tabella (caso limite)
            2'b01 : byte_out = byte_modbus; 
            2'b10 : byte_out = byte_aurora; 
            2'b11 : byte_out = byte_sma; 
            default: byte_out = 8'd1; 
        endcase
        
        
endmodule
