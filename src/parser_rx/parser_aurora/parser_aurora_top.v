/* Top-level del parser Aurora: collega parser_aurora_fsm e parser_aurora_dp,
espone l'interfaccia verso il frame_buffer esterno, il generatore CRC,
il modulo di check CRC/CS e i segnali di handshake/stato per fsm_rx.
*/
module parser_aurora_top (
    input wire clk,                 /* Clock di sistema (100 MHz, Basys3)                           */
    input wire rst,                 /* Reset asincrono attivo alto                                  */

    // Interfaccia ingresso RX / timer
    input wire rx_start,            /* Avvio parsing nuova trama Aurora dalla fsm_rx                */
    input wire rx_byte_valid,       /* Nuovo byte valido pronto dalla UART_RX                       */
    input wire [7:0] rx_byte,       /* Byte ricevuto dalla UART                                     */
    input wire resp_timeout,        /* Timeout globale di risposta dal timer                        */
    input wire inter_byte,          /* Superamento soglia inter-byte (1.5 char)                     */

    // Sincronizzazione con fsm_rx / check_crc_cs
    input wire check_start,         /* Avvia verifica CRC e congela rx_crc in ingresso a RX_CHECK   */

    // Stato / handshake verso fsm_rx
    output wire start_ready,        /* Identificazione di uno start valido per la trama             */
    output wire frame_end,          /* Fine trama (8 byte completati)                               */
    output wire error,              /* Segnalazione errore di protocollo/timeout/inter-byte         */

    // Verso frame_buffer esterno
    output wire ext_buf_we,         /* Abilitazione scrittura nel buffer esterno (byte 0...5)       */
    output wire [2:0] ext_buf_addr, /* Indice/offset di scrittura nel buffer esterno                */
    output wire [7:0] ext_buf_data, /* Dato da scrivere nel buffer esterno                          */

    // Verso CRC generator e check_crc_cs
    output wire crc_data_valid,     /* Qualifica byte valido per il calcolo del CRC (byte 0...5)    */
    output wire [7:0] crc_data,     /* Byte da inviare al generatore CRC                            */
    output wire [15:0] rx_crc       /* CRC ricevuto stabilizzato ({crc_h_reg, crc_l_reg})           */
);

    // Segnali di controllo interni tra parser_aurora_fsm e parser_aurora_dp
    wire count_en;                  /* Incrementa byte_cnt sul consumo del byte                     */
    wire count_clr;                 /* Azzera contatore, registri temporanei e byte_pending         */
    wire crc_en;                    /* Abilita l'invio del byte corrente al CRC generator           */
    wire buffer_we;                 /* Abilita la scrittura del byte corrente nel frame_buffer      */
    wire byte_consumer;             /* Richiede al datapath il consumo del byte pendente            */
	wire byte_pending;       		/* Byte in attesa di elaborazione nel registro del datapath     */
    wire [2:0] byte_cnt;     		/* Indice byte corrente nella trama (0...7)                     */

    // Istanza della macchina a stati del parser Aurora
    parser_aurora_fsm u_fsm (
        .clk(clk), .rst(rst),
        
        .rx_start(rx_start),
        .byte_pending(byte_pending),
        .byte_cnt(byte_cnt),
        .resp_timeout(resp_timeout),
        .inter_byte(inter_byte),
        
        .count_en(count_en),
        .count_clr(count_clr),
        .crc_en(crc_en),
        .buffer_we(buffer_we),
        .byte_consumer(byte_consumer),
        .frame_end(frame_end),
        .error(error),
        .start_ready(start_ready)
    );

    // Istanza del datapath del parser Aurora
    parser_aurora_dp u_dp (
        .clk(clk), .rst(rst),
        
        .rx_byte_valid(rx_byte_valid),
        .rx_byte(rx_byte),
        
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