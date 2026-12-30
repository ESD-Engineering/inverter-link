/* Top-level del parser Modbus:
   collega parser_modbus_fsm e parser_modbus_dp,
   espone l'interfaccia verso il frame_buffer esterno,
   il generatore CRC, il modulo di check CRC e i segnali
   di handshake/stato per fsm_rx.
*/

/* ATTENZIONE: questo modulo funziona se e solo se la lunghezza è nota (expected_length = 7 o 9 byte) */
/* Forse è meglio inserirlo in un registro, evitando quindi di modificarlo per tutta la durata		  */

module parser_modbus_top (
    input wire clk,                  /* Clock di sistema (100 MHz, Basys3) */
    input wire rst,                  /* Reset asincrono attivo alto */

    // Interfaccia ingresso RX / timer
    input wire rx_start,             /* Avvio parsing nuova risposta Modbus */
    input wire rx_byte_valid,        /* Nuovo byte valido pronto dalla UART_RX */
    input wire [7:0] rx_byte,        /* Byte ricevuto dalla UART */
    input wire [3:0] expected_length,/* Lunghezza prevista: 7 oppure 9 byte */
    input wire resp_timeout,         /* Timeout globale di risposta inverter */
    input wire inter_byte,           /* Superamento soglia inter-byte */
    input wire inter_frame,          /* Silenzio di fine trama raggiunto */

    // Sincronizzazione con fsm_rx / check_crc
    input wire check_start,          /* Acquisizione del CRC ricevuto in RX_CHECK */

    // Stato / handshake verso fsm_rx
    output wire start_ready,         /* Identificazione di uno start valido per la trama */
    output wire frame_end,           /* Fine trama strutturalmente e temporalmente corretta */
    output wire error,               /* Errore di protocollo/timeout/inter-byte */

    // Verso frame_buffer esterno
    output wire ext_buf_we,          /* Abilitazione scrittura nel buffer esterno */
    output wire [3:0] ext_buf_addr,  /* Indice/offset di scrittura nel buffer */
    output wire [7:0] ext_buf_data,  /* Byte da scrivere nel buffer */

    // Verso CRC generator e check_crc
    output wire crc_data_valid,      /* Qualifica byte valido per il calcolo CRC */
    output wire [7:0] crc_data,      /* Byte da inviare al generatore CRC */
    output wire [15:0] rx_crc        /* CRC ricevuto stabilizzato ({crc_h_reg, crc_l_reg}) */
);

    // Segnali di controllo interni tra parser_modbus_fsm e parser_modbus_dp
    wire count_en;                   /* Incrementa byte_cnt sul consumo del byte */
    wire count_clr;                  /* Azzera contatore, registri temporanei e byte_pending */
    wire crc_en;                     /* Abilita l'invio del byte corrente al CRC generator */
    wire buffer_we;                  /* Abilita scrittura del byte nel frame_buffer */
    wire byte_consumer;              /* Richiede il consumo del byte pendente */

    wire byte_pending;               /* Byte in attesa di elaborazione nel datapath */
    wire [3:0] byte_cnt;             /* Indice del prossimo byte da consumare (0...9) */


    // Istanza della macchina a stati del parser Modbus
    parser_modbus_fsm u_fsm (
        .clk(clk), .rst(rst),

        .rx_start(rx_start),
        .byte_pending(byte_pending),
        .byte_cnt(byte_cnt),
        .expected_length(expected_length),
        .resp_timeout(resp_timeout),
        .inter_byte(inter_byte),
        .inter_frame(inter_frame),

        .count_en(count_en),
        .count_clr(count_clr),
        .crc_en(crc_en),
        .buffer_we(buffer_we),
        .byte_consumer(byte_consumer),
        .frame_end(frame_end),
        .error(error),
        .start_ready(start_ready)
    );


    // Istanza del datapath del parser Modbus
    parser_modbus_dp u_dp (
        .clk(clk), .rst(rst),

        .rx_byte_valid(rx_byte_valid),
        .rx_byte(rx_byte),
        .expected_length(expected_length),

        .count_en(count_en),
        .count_clr(count_clr),
        .crc_en(crc_en),
        .buffer_we(buffer_we),
        .byte_consumer(byte_consumer),

        .check_start(check_start),

        .byte_pending(byte_pending),
        .byte_cnt(byte_cnt),

        .ext_buf_we(ext_buf_we),
        .ext_buf_addr(ext_buf_addr),
        .ext_buf_data(ext_buf_data),

        .crc_data_valid(crc_data_valid),
        .crc_data(crc_data),
        .rx_crc(rx_crc)
    );

endmodule
