/* Top-level del parser SunnyNet (SMA Data1):
   collega parser_sunnynet_fsm e parser_sunnynet_dp,
   espone l'interfaccia verso il frame_buffer esterno,
   il generatore di checksum, il registro di integrità e i segnali
   di handshake/stato per fsm_rx.
*/

module parser_sunnynet_top (
    input wire clk, rst,            /* Clock di sistema (100 MHz, Basys3) e reset asincrono     */            

    // Interfaccia ingresso RX / timer
    input wire rx_start,            /* Avvio parsing nuova risposta SunnyNet                    */
    input wire rx_byte_valid,       /* Nuovo byte valido pronto dalla UART_RX                   */
    input wire [7:0] rx_byte,       /* Byte ricevuto dalla UART                                 */
    input wire resp_timeout,        /* Timeout globale di risposta inverter                     */
    input wire inter_byte,          /* Superamento soglia inter-byte (1.5*t_char)               */

    // Sincronizzazione con fsm_rx / check checksum
    input wire check_start,         /* Acquisizione/stabilità del checksum ricevuto             */

    // Stato / handshake verso fsm_rx
    output wire start_ready,        /* Identificazione di uno start valido per la trama         */
    output wire frame_end,          /* Fine trama strutturalmente e temporalmente corretta      */
    output wire error,              /* Errore di protocollo/timeout/inter-byte/stop             */

    // Verso frame_buffer esterno
    output wire ext_buf_we,         /* Abilitazione scrittura nel buffer esterno                */
    output wire [8:0] ext_buf_addr, /* Indice/offset di scrittura nel buffer (byte_cnt - 4)     */
    output wire [7:0] ext_buf_data, /* Byte da scrivere nel buffer                              */

    // Verso generatore checksum e controllo integrità
    output wire cs_data_valid,      /* Qualifica byte valido per il calcolo checksum            */
    output wire [7:0] cs_data,      /* Byte da inviare al generatore checksum                   */
    output wire [15:0] rx_checksum  /* Integrità ricevuta stabilizzata ({crc_h_reg, crc_l_reg}) */
);

    // Segnali di controllo interni tra parser_sunnynet_fsm e parser_sunnynet_dp
    wire count_en;                  /* Incrementa byte_cnt sul consumo del byte                 */
    wire count_clr;                 /* Azzera contatore, registri temporanei e byte_pending     */
    wire cs_en;                     /* Abilita l'invio del byte corrente al checksum generator  */
    wire buffer_we;                 /* Abilita scrittura del byte nel frame_buffer              */
    wire byte_consumer;             /* Richiede il consumo del byte pendente                    */

    // Segnali di stato/framing interni tra datapath e FSM
    wire byte_pending;              /* Byte in attesa di elaborazione nel datapath              */
    wire [8:0] byte_cnt;            /* Indice del byte corrente (0...511, utili fino a 266)     */
    wire [7:0] payload_length;      /* Lunghezza campo L registrata dal preambolo               */
    wire [8:0] payload_end;         /* Indice del primo byte del checksum (11 + L)              */
    wire [8:0] integrity_end;       /* Indice del byte di stop atteso (payload_end + 2)         */
    wire start_valid;               /* Preambolo (0x68, L, L, 0x68) riconosciuto                */
    wire start_error;               /* Errore nel preambolo o incongruenza tra i due L          */
    wire stop_valid;                /* Byte di stop coerente con 0x16                           */

    // Istanza della macchina a stati del parser SunnyNet
    parser_sunnynet_fsm u_fsm (.clk(clk), .rst(rst),
        .rx_start(rx_start),
        .byte_pending(byte_pending),
        .resp_timeout(resp_timeout),
        .inter_byte(inter_byte),

        .byte_cnt(byte_cnt),
        .payload_end(payload_end),
        .integrity_end(integrity_end),
        .start_valid(start_valid),
        .start_error(start_error),
        .stop_valid(stop_valid),

        .count_en(count_en),
        .count_clr(count_clr),
        .cs_en(cs_en),
        .buffer_we(buffer_we),
        .byte_consumer(byte_consumer),
        .frame_end(frame_end),
        .error(error),
        .start_ready(start_ready)
    );

    // Istanza del datapath del parser SunnyNet
    parser_sunnynet_dp u_dp (.clk(clk), .rst(rst),
        .rx_byte_valid(rx_byte_valid),
        .rx_byte(rx_byte),

        .count_en(count_en),
        .count_clr(count_clr),
        .cs_en(cs_en),
        .buffer_we(buffer_we),
        .byte_consumer(byte_consumer),

        .check_start(check_start),

        .byte_pending(byte_pending),
        .byte_cnt(byte_cnt),
        .payload_length(payload_length),
        .start_valid(start_valid),
        .start_error(start_error),
        .stop_valid(stop_valid),
        .payload_end(payload_end),
        .integrity_end(integrity_end),

        .ext_buf_we(ext_buf_we),
        .ext_buf_addr(ext_buf_addr),
        .ext_buf_data(ext_buf_data),

        .cs_data_valid(cs_data_valid),
        .cs_data(cs_data),
        .rx_checksum(rx_checksum)
    );

endmodule