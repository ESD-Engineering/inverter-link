// Modulo top per elaborare un parola della device table

module elaborate_word_top(
    input wire clk, rst, start_building, 
    input wire [47:0] device_table_word,
    output wire write_fifo, last_word,  
    output wire [7:0] byte_out, 
    output wire last_message_byte
    );
    
    // segnali interni. 
    wire en_address_counter, hit_message_byte,
        hit_crc_or_cs,   
         clear_crc_or_cs_counter, 
         en_crc_or_cs_counter, 
         one_byte_done, clear_address_counter; 
    
    // Istanziamo il controllo. 
    elaborate_device_table_word_fsm_controller ELABORATE_DEVICE_TABLE_WORD_CONTROLLER (.clk(clk), .rst(rst),
                                                                                       .start_building(start_building), 
                                                                                       .hit_message_byte(hit_message_byte),
                                                                                       .hit_crc_or_cs(hit_crc_or_cs), 
                                                                                       .one_byte_done(one_byte_done),
                                                                                       .write_fifo(write_fifo), 
                                                                                       .en_address_counter(en_address_counter), 
                                                                                       .start_crc(start_crc),
                                                                                       .start_cs(start_cs), 
                                                                                       .clear_crc_or_cs_counter(clear_crc_or_cs_counter), 
                                                                                       .en_crc_or_cs_counter(en_crc_or_cs_counter), 
                                                                                       .last_message_byte(last_message_byte));
    
    // Istanziamo il datapath. 
    elaborate_device_table_word_datapath ELABORATE_DEVICE_TABLE_WORD_DP (.clk(clk), .rst(rst),
                                                                         .start_crc(start_crc),
                                                                         .start_cs(start_cs),  
                                                                         .en_address_counter(en_address_counter), 
                                                                         .device_table_word(device_table_word),
                                                                         .en_crc_or_cs_counter(en_crc_or_cs_counter), 
                                                                         .clear_crc_or_cs_counter(clear_crc_or_cs_counter),
                                                                         .one_byte_done(one_byte_done), 
                                                                         .byte_out(byte_out), .last_word(last_word), 
                                                                         .hit_message_byte(hit_message_byte),
                                                                         .hit_crc_or_cs(hit_crc_or_cs));
                                                                            
endmodule
