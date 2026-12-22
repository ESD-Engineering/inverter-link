
module crc_generator_top(
    input wire clk, rst, start,
    input wire [7:0] data_in, // segnale che indica un byte di messaggio. 
    input wire [1:0] sel_protocol, // segnale che viene da un controllo in risposta a un accesso in memoria, probabilmente id di un protocollo (dobbiamo trovare una codifica adeguata)
    input wire reg_count_is_2,  // segnale che viene da qualche memoria, (tabella dei dispositiv) è legato al modbus e a quanti registri occupa la grandezza.
    output wire finish, // segnale che dice che il calcolo è finito.
    output wire one_byte_done, // segnale alto quando è stato elaborato un byte. 
    output wire [15:0] crc_out // crc che viene generato (se ci serve)
    );
    
    // Segnali interni. 
    wire en_save_crc, en_save_data, clear, 
         en_shift, en_xor, 
         en_8, en_len,
         hit_len; 
    
    // Istanziamo il datapath. 
    crc_generator_datapath DUT_DP (.clk(clk), .rst(rst), .data_in(data_in), .sel_protocol(sel_protocol), 
                     .reg_count_is_2(reg_count_is_2), .en_save_crc(en_save_crc), 
                     .en_save_data(en_save_data), .clear(clear), .en_shift(en_shift), 
                     .en_xor(en_xor), .finish(finish), .en_8(en_8), .en_len(en_len),
                     .hit8(one_byte_done), .hit_len(hit_len), .crc_out(crc_out));
    
    // Istanziamo il controllo. 
    crc_generator_fsm_controller DUT_CRC_GENERATOR_FSM_CONTROLLER(.clk(clk), .rst(rst), .start(start), .hit_8(one_byte_done), 
                                                                  .hit_len(hit_len), .en_len(en_len), .en_xor(en_xor), 
                                                                  .en_shift(en_shift), .finish(finish), .en_save_crc(en_save_crc), 
                                                                  .en_save_data(en_save_data), .clear(clear), .en_8(en_8));  
endmodule
