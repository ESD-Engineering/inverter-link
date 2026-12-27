// Questo modulo seppur sia un semplice contatore, non può 
// essere implementato con un contatore normale, in quanto
// pure lui è specifico per il nostro problema. 


module get_protocol_engine_byte_address_counter(
    input wire clk, rst, en,  
    input wire [1:0] protocol_id, // id del protocollo (2 bit più significativi della parola della device table)
    output reg [3:0] address_protocol_engine, 
    output wire hit_message_byte 
    );
    
    reg [3:0] count_next; 
    
    // Memorizzazione. 
    always @(posedge clk, posedge rst)
        if(rst == 1'b1) address_protocol_engine <= 4'd0; 
        else address_protocol_engine <= count_next; 
        
    // Il comportamento del contatore è sempre lo stesso, ma count_max questa volta è un segnale. 
    reg [3:0] count_max; 
    always @(address_protocol_engine, en, count_max) 
        if(address_protocol_engine == count_max && en==1'b1) count_next = 4'd0; 
        else if(en==1'b1) count_next = address_protocol_engine + 1'b1;
        else count_next = address_protocol_engine; 
        
    // Definiamo count_max in base al protocollo che stiamo usando.
    always @(protocol_id)
        case(protocol_id)
            2'b01: count_max = 4'd5; // modbus 
            2'b10: count_max = 4'd7; // aurora
            2'b11: count_max = 4'd13; // sma 
            default : count_max = 4'd0; 
         endcase
     
     assign hit_message_byte = (address_protocol_engine == count_max) ?  1'b1: 1'b0; 
     
endmodule
