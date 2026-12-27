module fsm_protocol_top(
    input wire rst, clk,            // Reset asincrono attivo alto e clock di sistema (100MHz)

    // Interfaccia verso esterno / fsm_ctrl 
    input wire start_cmd,           // Comando esterno: avvia transazione TX -> RX
    input wire silence_ok,          // Dal timer t3.5: bus libero
    input wire turn_done,           // Dal timer turnaround: transceiver pronto
    
    output wire de,                 // Driver Enable RS-485
    output wire nre,                // Receiver Enable negato RS-485
    output wire turn_timer_en,      // Abilita contatore turnaround
    output wire busy,               // Transazione in corso

    // Interfaccia TX (verso Buffer/Builder e uart_transmitter)
    input wire byte_ready,          // Dal buffer/builder TX
    input wire uart_tx_done,        // Da uart_transmitter
    input wire frame_built,         // Dal builder TX (ultimo byte)
    
    output wire req,                // Richiesta prossimo byte al builder TX
    output wire uart_tx_start,      // Avvio invio seriale verso uart_transmitter

    // Interfaccia RX (verso uart_receiver, frame buffer, Timer e CRC) 
    input wire rx_byte_valid,       // Da uart_receiver
    input wire start_valid,         // Dal parser: primo byte valido
    input wire resp_timeout,        // Dal timer: scaduta attesa risposta
    input wire buf_full,            // Dal frame buffer RX (pieno / overflow)
    input wire byte_timeout,        // Dal timer: timeout inter-byte
    input wire frame_end,           // Dal parser/timer: fine frame
    input wire integrity_ok,        // Dal blocco CRC/checksum
    input wire integrity_err,       // Dal blocco CRC/checksum
    input wire flush_done,          // Dal frame buffer RX (azzeramento/reset completato)
    input wire payload_done,        // Dal blocco memoria
    
    output wire buf_wr,             // Scrittura byte nel frame buffer RX
    output wire check_start,        // Avvio/chiusura verifica CRC/checksum
    output wire buf_flush,          // Azzeramento/svuotamento frame buffer RX
    output wire payload_rd,         // Lettura payload dal frame buffer RX
    output wire mem_wr,             // Scrittura memoria finale
    output wire rx_ok,              // Frame valido ricevuto
    output wire error               // Errore in ricezione
);

    // Segnali interni di handshake tra fsm_ctrl e le due sub-FSM
    wire w_tx_start;
    wire w_tx_done;
    wire w_rx_start;
    wire w_rx_done;

    // 1. Orchestratore principale
    fsm_ctrl u_fsm_ctrl (.clk(clk), .rst(rst),
        
        .start_cmd(start_cmd),
        .silence_ok(silence_ok),
        .turn_done(turn_done),
        .tx_done(w_tx_done),
        .rx_done(w_rx_done),
        
        .de(de),
        .nre(nre),
        .tx_start(w_tx_start),
        .rx_start(w_rx_start),
        .turn_timer_en(turn_timer_en),
        .busy(busy)
    );

    // 2. Macchina a stati di trasmissione
    fsm_tx u_fsm_tx (.clk(clk), .rst(rst),
        
        .tx_start(w_tx_start),
        .byte_ready(byte_ready),
        .uart_tx_done(uart_tx_done),
        .frame_built(frame_built),
        
        .req(req),
        .start(uart_tx_start),
        .tx_done(w_tx_done)
    );

    // 3. Macchina a stati di ricezione
    fsm_rx u_fsm_rx (.clk(clk), .rst(rst),
        
        .rx_start(w_rx_start),
        .rx_byte_valid(rx_byte_valid),
        .start_valid(start_valid),
        .resp_timeout(resp_timeout),
        .buf_full(buf_full),
        .byte_timeout(byte_timeout),
        .frame_end(frame_end),
        .integrity_ok(integrity_ok),
        .integrity_err(integrity_err),
        .flush_done(flush_done),
        .payload_done(payload_done),
        
        .buf_wr(buf_wr),
        .check_start(check_start),
        .buf_flush(buf_flush),
        .payload_rd(payload_rd),
        .mem_wr(mem_wr),
        .rx_ok(rx_ok),
        .error(error),
        .rx_done(w_rx_done)
    );

endmodule