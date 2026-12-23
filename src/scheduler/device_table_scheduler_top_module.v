// Questo modulo rappresenta il modulo top dell'intero sistema 
// dello schedueler, compreso di datapath e controllo. 

module device_table_scheduler_top_module(
    input wire clk, rst, // segnale di controllo
    input wire table_ok, // viene dal modulo che egestisce la comunicazione con il PC. Alto quando la device table è stata scritta correttamente
    input wire cycle_done, // alto quando è stato concluso un ciclo di interrogazione. 
    input wire [47:0] device_table_word, // parola che viene direttamente dalla RAM dei dispositivi.
    output wire [7:0] byte_out, // byte in uscita verso la trasmissione
    output wire [6:0] addr, // indirizzo corrente della tabella dei dispositivi. 
    output wire read_word, // segnale che indica che stiamo facendo una lettura, servirà sicuramente per gestire gli accessi
    output wire write_fifo, // segnale che serve per scrivere il byte in uscita nella FIFO
    output wire start_query, // deve andare verso un altro sistema
    output wire last_message_byte // alto quando il byte_out è l'ultimo del frame. 
    );
    
    // Istanziamo il controllo. 
    wire all_read, en_addr_counter, clear_counter_addr, start_building; 
    table_device_scheduler_fsm_controller TABLE_DEVICE_SCHEDULER_FSM_CONTROLLER (.clk(clk), .rst(rst), .table_ok(table_ok), 
                                                                                 .cycle_done(cycle_done), .all_read(all_read), 
                                                                                 .en_addr_counter(en_addr_counter), .
                                                                                 read_word(read_word),
                                                                                 .clear_counter_addr(clear_counter_addr), 
                                                                                 .start_query(start_query), 
                                                                                 .start_building(start_building));
    
    // Istanziamo il datapath. 
    table_device_scheduler_datapath TABLE_DEVICE_SCHEDULER_DATAPATH (.clk(clk), .rst(rst), .en_addr_counter(en_addr_counter), 
                                                                     .current_device_table_word(device_table_word),
                                                                     .read_word(read_word), .clear_counter_addr(clear_counter_addr), 
                                                                     .start_building(start_building), 
                                                                     .all_read(all_read), .addr(addr), .write_fifo(write_fifo), 
                                                                     .byte_out(byte_out),
                                                                     .last_message_byte(last_message_byte));
                                                                      
endmodule
