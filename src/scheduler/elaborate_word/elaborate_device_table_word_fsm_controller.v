// Macchina a stati atta a implementare il controllo 
// del modulo che elabora una parola di memoria dalla 
// device table

module elaborate_device_table_word_fsm_controller(
    input wire clk, rst, start_building, hit_message_byte, one_byte_done, 
    input wire hit_crc_or_cs, // serve a contare i cicli di clock necessari a scrivere nell FIFO i byte di crc o cs e stop.  
    output reg write_fifo, en_address_counter, start_crc, start_cs,  clear_crc_or_cs_counter, en_crc_or_cs_counter, last_message_byte  
    );
    
    // Spiegazione degli stati: 
    // 1) IDLE -> aspetta semplicemente che venga richiesta un'elaborazione dallo scheduler; 
    // 2) BUILD_BYTE -> costruisce il byte corrente del messaggio; 
    // 3) WAITC_CRC -> dato che il byte, non appena viene "creato" viene mandato anche al CRC, la cui temporizzazione 
    //                  è molto più lenta, aspettiamo che il sistema che genera il CRC elabori un byte; 
    // 4) WRITE_FIFO -> scrive il byte nella FIFO che verrà usata dal sistema della trasmissione.
    
    parameter IDLE=3'b000, BUILD_BYTE=3'b001, WAIT_CRC = 3'b010, WRITE_FIFO=3'b011, WRITE_CRC=3'b100, NEXT_MESSAGE=3'b101; 
    
    // Stato e stato successivo. 
    reg[2:0] state, state_next; 
    
    // Memorizzazione dello stato. 
    always @(posedge clk, posedge rst)
        if(rst==1'b1) state <= IDLE; 
        else state <= state_next; 
    
    // Tabella dello stato successivo. 
    always @(state, start_building, hit_message_byte, one_byte_done, hit_crc_or_cs)
        case(state)
            IDLE: if(start_building==1'b1) state_next = BUILD_BYTE; 
                  else state_next = IDLE; 
            BUILD_BYTE: state_next=WAIT_CRC; 
            WAIT_CRC: if(one_byte_done == 1'b1) state_next = WRITE_FIFO; 
                      else state_next = WAIT_CRC;  
            WRITE_FIFO: if(hit_message_byte == 1'b1) state_next = WRITE_CRC; 
                        else state_next = BUILD_BYTE; 
            WRITE_CRC: if(hit_crc_or_cs==1'b1) state_next = NEXT_MESSAGE; 
                       else state_next = WRITE_CRC;
            NEXT_MESSAGE: state_next = IDLE;    
            default: state_next = IDLE; 
         endcase
     
     // Tabella delle uscite
     always @(state, start_building, hit_message_byte, one_byte_done, hit_crc_or_cs)
        case(state)
            IDLE: begin 
                        write_fifo = 1'b0; 
                        en_address_counter = 1'b0; 
                        start_crc=1'b0;
                        start_cs=1'b1; 
                        en_crc_or_cs_counter=1'b0; 
                        clear_crc_or_cs_counter=1'b1;
                        last_message_byte = 1'b0;   
                  end
            BUILD_BYTE: begin 
                            write_fifo = 1'b0; 
                            en_address_counter = 1'b0; 
                            start_crc=1'b1;
                            start_cs=1'b0;  
                            en_crc_or_cs_counter=1'b0; 
                            clear_crc_or_cs_counter=1'b1; 
                            last_message_byte = 1'b0;
                        end
            WAIT_CRC: begin 
                            write_fifo = 1'b0; 
                            en_address_counter = 1'b0; 
                            start_crc=1'b1;
                            start_cs=1'b0;  
                            en_crc_or_cs_counter=1'b0; 
                            clear_crc_or_cs_counter=1'b0; 
                            last_message_byte = 1'b0;
                        end
            WRITE_FIFO: begin
                            write_fifo = 1'b1;
                            start_cs=!hit_message_byte; 
                            start_crc = !hit_message_byte;
                            clear_crc_or_cs_counter = 1'b0;
                            en_address_counter = !hit_message_byte;
                            en_crc_or_cs_counter = 1'b0;
                            last_message_byte = 1'b0;
                        end
            WRITE_CRC: begin 
                            write_fifo=1'b1; 
                            en_address_counter=1'b0; 
                            start_crc=1'b0; 
                            start_cs=1'b0; 
                            en_crc_or_cs_counter=1'b1; 
                            clear_crc_or_cs_counter = 1'b0; 
                            last_message_byte = 1'b0; 
                        end
            NEXT_MESSAGE: begin 
                             write_fifo=1'b0; 
                             en_address_counter=1'b1; 
                             start_crc=1'b0; 
                             start_cs=1'b1; 
                             en_crc_or_cs_counter=1'b0; 
                             clear_crc_or_cs_counter=1'b1;
                             last_message_byte = 1'b1;
                           end
            
            default: {write_fifo, en_address_counter, start_crc, start_cs, 
                       en_crc_or_cs_counter, clear_crc_or_cs_counter, last_message_byte} = 7'b0000000; 
        endcase      
        
        
endmodule
