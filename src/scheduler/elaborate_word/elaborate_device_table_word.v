// Datapath del sistema che deve elaborare una singola word di memoria. 

module elaborate_device_table_word_datapath(
    input wire clk, rst, en_address_counter,  
    input wire [47:0] device_table_word,                            // parola dalla device table                                   // si alza quando crc o cs hanno finito. 
    input wire en_crc_or_cs_counter, clear_crc_or_cs_counter,       // segnali dei contatori per il crc o il cs. 
    input wire start_crc,                                           // segnale alto quando bisogna far partire il crc generator
    input wire start_cs,                                            // segnale alto quando bisogna far partire il checksum    
    output wire one_byte_done,                                      // segnale che viene dal CRC e dice che un byte è stato elaborato. 
    output wire [7:0] byte_out,                                     // byte in uscita verso la FIFO in trasmissione
    output wire last_word,                                          // segnale alto quando la parola letta è l'ultima (device_table_word[47:46]==2'b00).
    output wire hit_message_byte,                                   // alto quando abbiamo completatto un messaggio (senza contare crc o checksum).
    output wire hit_crc_or_cs
    );
    
    // Byte in uscita per ogni protocollo. 
    wire [7:0] byte_modbus, byte_aurora, byte_sma;
    
    // byte_sel dovrà essere l'uscita di get_protocol_engine_byte_address. 
    wire [3:0] byte_sel; 
    
    // Byte di messaggio. 
    wire [7:0] byte_message; 
    
     // Dobbiamo avere uno di quei "multiplexeer" per protocollo. DEVO RINOMINARE TUTTO!! 
    mux_6x1_with_parameter MODBUS_MUX (.device_table_word(device_table_word), .byte_sel(byte_sel), .byte_out(byte_modbus));
    mux_8x1_with_parameter AURORA_MUX (.device_table_word(device_table_word), .byte_sel(byte_sel), .byte_out(byte_aurora));
    mux_13x1_with_parameter SMA_MUX (.device_table_word(device_table_word), .byte_sel(byte_sel), .byte_out(byte_sma));
    
    // Adesso istanziamo il contatore get_protocol_engine_address_counter
    get_protocol_engine_byte_address_counter GET_ENGINE_ADDRESS (.clk(clk), .rst(rst), .en(en_address_counter), 
                                                            .protocol_id(device_table_word[47:46]), 
                                                            .address_protocol_engine(byte_sel), 
                                                            .hit_message_byte(hit_message_byte));
     
     // Il byte in uscita è quella del mux 3x1. 
     mux_3x1_byte_out MUX_BYTE_TX_OUT (.byte_modbus(byte_modbus), .byte_aurora(byte_aurora), .byte_sma(byte_sma), 
                                        .protocol_id(device_table_word[47:46]), 
                                        .byte_out(byte_message));
                                        
    // Istanziamo i due contatori che servono a farci scrivere il crc o il cs. 
    wire [1:0] outCount_crc, outCount_cs; // segnali interni dei valori contati.  
    wire hit_crc, hit_cs; 
    
    // Contatore del CRC. 
    parametric_counter_max_with_clear #(.count_max(2)) CRC_COUNTER (.clk(clk), .rst(rst), .en(en_crc_or_cs_counter), 
                                                                    .clear(clear_crc_or_cs_counter), 
                                                                    .outCount(outCount_crc), .hit_max(hit_crc));
    
    // Contatore del checksum. 
    parametric_counter_max_with_clear #(.count_max(3)) CS_COUNTER (.clk(clk), .rst(rst), .en(en_crc_or_cs_counter), 
                                                                   .clear(clear_crc_or_cs_counter), 
                                                                   .outCount(outCount_cs), .hit_max(hit_cs)); 
                                                                   
    // Se siamo arrivati alla fine, abbiamo due possibilità:
    // 1) per i protocolli modbus, aurora dobbiamo concatenare i byte di CRC; 
    // 2) per il protocollo sma dobbiamo concatenare due byte di checksum e uno di stop. 
    // Quindi prendiamo due segnali interni con i due possibili frame finali.  
    wire [7:0] frame_end_crc, frame_end_cs; 
    
    // Segnali interni per il crc o il cs che vengono generati. 
    // Qui dentro ci mettiamo i crc e i checksum che arrivano direttamente dai moduli. 
    // Non possiamo mettere i risultati direttamente negli appositi frame_end in quanto 
    // l'ordine dei byte che vengono calcolati non coincide con l'ordine nel frame. 
    // Per fare un semplice esempio, il CRC deve stare in ordine byte basso byte alto 
    // e viene calcolato con l'ordine opposto. 
    wire [15:0] crc_frame; 
    wire [15:0] check_sum; 
   
    
    // Segnale di controllo che indica che il crc o il cs sono validi.
    wire valid_cs, valid_crc;  
    wire valid_crc_or_cs; 
    
    assign valid_crc_or_cs = (device_table_word[47:46]==2'b01 || device_table_word[47:46]==2'b10) ? valid_crc : valid_cs;
    
    // Assegnamo i byte di crc. 
    assign frame_end_crc = outCount_crc == 2'b01 ? crc_frame[15:8] : crc_frame[7:0]; 
    
    // Conserviamo l'ultimo byte per il checksum.
    // Questo è fondamentale semplicemente perché per motivi di temporizzazione 
    // saltati fuori in simulazione, l'ultimo byte non viene accumulato, 
    // quindi la soluzione più semplice che non stravolgeva completamente la
    // progettazione dell'intero sistema era quella di salvare l'ultimo byte 
    // e accumularlo solo alla fine.  
    wire [7:0] last_byte;
    assign last_byte = hit_message_byte == 1'b1 ? byte_message : 8'd0; 
    
    // Il checksum finale contiene anche l'ultimo byte. 
    wire [15:0] check_sum_final;
    assign check_sum_final = check_sum + last_byte;
      
    // Assegnamo ora i byte di checksum 
    assign frame_end_cs = (outCount_cs == 2'd0) ? check_sum_final[7:0]  : // byte basso cs
                      (outCount_cs == 2'd1) ? check_sum_final[15:8] : // byte alto cs
                                              8'h16; // byte stop
    
    // Istanziamo il modulo che serve a tradurre i segnali di selezione.
    // Questo è fondamentale in quanto, essendo la dimensione del frame in trasmissione e ricezione 
    // diversa per lo stesso protocollo, nel modulo del CRC si è dovuti ricorrere a una
    // codifica diversa da quella usata nella tabella dei dispositivi, che deve discriminare 
    // solo il protocollo. In ricezione, ci deve essere un altro modulo come questo chiamato 
    // translator_rx. 
    
    wire [1:0] sel_crc_protocol; 
    wire reg_count_is_2;  
    translator_tx DUT_TRANSLATOR_TX (.word(device_table_word), 
                                     .reg_count_is_2(reg_count_is_2), 
                                     .sel_protocol(sel_crc_protocol)); 
    
    // Istanziamo il modulo per calcolare il crc qui dentro così da poter assegnare anche il segnale crc_frame.  
    wire one_byte_done_crc; // segnale solo per il crc, indica che un byte è stato elaborato dalla circuiteria. 
    crc_generator_top DUT_CRC_GENERATOR_TX (.clk(clk), .rst(rst), .start(start_crc), 
                                            .data_in(byte_message), .sel_protocol(sel_crc_protocol), 
                                            .reg_count_is_2(reg_count_is_2), .finish(valid_crc), 
                                            .one_byte_done(one_byte_done_crc), .crc_out(crc_frame)); 
    
    // Istanziamo il modulo per calcolare il checksum.
    // Come data valid uso en_address_counter perché si alza ogni volta che passiamo al byte successivo. 
    wire cs_data_valid;
    assign cs_data_valid = en_address_counter && (byte_sel >= 4'd4) && (byte_sel <= 4'd13);

    checksum CHECKSUM_TX (.clk(clk), .rst(rst), .clear(start_cs), .data_valid(cs_data_valid), 
                          .last_word(hit_message_byte), .data_in(byte_message), .checksum_out(check_sum), 
                          .valid_out(valid_cs)); 
    
    // Assegnamo il frame end definitivo.
    // 01 = Modbus 10 = Aurora
    wire [7:0] frame_end; 
    assign frame_end = (device_table_word[47:46] == 2'b01 || device_table_word[47:46] == 2'b10) ? frame_end_crc : frame_end_cs;
    
    // Dobbiamo assegnare anche one_byte_done in base alla codifica del protocollo. 
    // Se dobbiamo fare il checksum, un byte viene elaborato in un ciclo di clock, quindi 
    // dato che questo segnale serve per far uscire la macchina a stati dallo stato in cui 
    // aspetta, il ciclo di clock è già presente di suo. Invece per il crc abbiamo bisogno 
    // di 9 cicli di clock per byte. Avere una macchina a stati di questo tipo non è fondamentale a livello 
    // funzionale, ma solo a livello di semplicità di progettazione. 
    // Infatti non facendo in questo modo, avremmo dovuto inserire una FIFO anche qui
    // così da poter trasmettere il byte al modulo del CRC seguendo i tempi del CRC. 
    // Facendo invece come abbiamo fatto, noi elaboriamo un byte più lentamente (velocità che non 
    // ci interessa in quanto la trasmissione avviene ancora più lentamente), e mandiamo 
    // al modulo del CRC il byte appena generato. 
    assign one_byte_done = (device_table_word[47:46] == 2'b01 || device_table_word[47:46] == 2'b10) ? one_byte_done_crc : 1'b1; 
    
    // Se il crc o il cs hanno finito, dobbiamo scrivere in FIFO i frame finali.
    // Il byte out è l'unico che esce da questo modulo. Se il contatore del crc o del cs
    // è abilitato, significa che i byte del messaggio (di dato) sono finiti, quindi il 
    // byte che deve uscire è uno di quelli ottenuti con la correzione d'errore. 
    assign byte_out = en_crc_or_cs_counter == 1'b0 ? byte_message : frame_end; 
    
    // Assegnamo hit_max
    // 01 = Modbus, 10 = Aurora.
    assign hit_crc_or_cs = (device_table_word[47:46]==2'b01 || device_table_word[47:46]==2'b10) ? hit_crc : hit_cs;  
    
    // Assegnamo il segnale last_word. 
    assign last_word = device_table_word[47:46] == 2'b00 ? 1'b1 : 1'b0;                                                         
       
endmodule
