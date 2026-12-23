// Modulo che implementa il datapath dello scheduler. 
// Questo datapath è composto da: 
// 1) addr_counter -> contatore per tenere memoria del prossimo indirizzo che dobbiamo leggere;
// 2) count_words -> contatore per tenere memoria del numero di parole lette;
// 3) elaborate_word -> sistema completo di datapath e controllo che elabora una singola parola della device table.
// Per i contatori in realtà ne possiamo usare anche solo uno, in quanto il numero massimo di indirizzi corrisponde
// anche al numero massimo di parole che possiamo leggere 

module table_device_scheduler_datapath(
    input wire clk, rst, // clock e reset del sistema
    input wire en_addr_counter, // abilitazione del contatore.    
    input wire [47:0] current_device_table_word, // dato da elaborare. 
    input wire read_word, // viene dal controllo
    input wire clear_counter_addr, // pulisce il contatore. 
    input wire start_building, // deve andare verso elaborate word
    output wire all_read, // ci dice quando la memoria è stata letta tutta. 
    output wire [6:0] addr, // indirizzo che vogliamo leggere (uscita del contatore)
    
    // Uscite del blocco elaborate_word
    output wire write_fifo, // abilita la scrittura nella FIFO
    output wire [7:0] byte_out, // byte del messaggio da mandare in trasmissione. 
    output wire last_message_byte // indica che il byte_out è l'ultimo del frame. 
    );
    
    // Contatore degli indirizzi da leggere.
    wire hit_num_max_words; // alto quando raggiungiamo il numero massimo di parole che possiamo leggere (128)
    parametric_counter_max_with_clear #(.count_max(128)) ADDR_COUNTER(.clk(clk), .rst(rst), .en(en_addr_counter), 
                                                                       .clear(clear_counter_addr), .outCount(addr), 
                                                                       .hit_max(hit_num_max_words));
    
    // Istanziamo il blocco elaborate_word
    wire last_word; // ci dice se la riga corrente è l'ultima.
    wire valid_crc_or_cs, hit_crc_or_cs;  
    elaborate_word_top ELABORATE_WORD_BLOCK (.clk(clk), .rst(rst), .start_building(start_building),
                                             .device_table_word(current_device_table_word), 
                                             .write_fifo(write_fifo), 
                                             .last_word(last_word), 
                                             .byte_out(byte_out), 
                                             .last_message_byte(last_message_byte));
     
         
    // Adesso possiamo assegnare all_read in questo modo: 
    assign all_read = last_word || hit_num_max_words; 
       
                               
endmodule
