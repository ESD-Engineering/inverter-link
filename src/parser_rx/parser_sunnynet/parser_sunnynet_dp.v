/* Il datapath del parser (SunnyNet / SMA Data1) avrà un registro di ingresso,
un contatore di frame, verifica preambolo/stop, interfaccia verso il buffer
e registri di integrità in uscita per il checksum (da 16 bit)
*/

module parser_sunnynet_dp(
    input wire clk, rst,                /* Segnali di sistema, clock a 100MHz (Basys3)                  */
    input wire rx_byte_valid,           /* Nuovo byte pronto dalla UART_RX                              */
    input wire [7:0] rx_byte,           /* Byte ricevuto dalla UART                                     */

    // Segnali da parser_sunnynet_fsm
    input wire count_en,                /* Abilita il conteggio dei byte                                */
    input wire count_clr,               /* Clear del contatore e dei registri di trama                  */
    input wire cs_en,                   /* Abilita l'invio dei byte al checksum generator               */
    input wire buffer_we,               /* Abilita la scrittura del byte al buffer                      */
    input wire byte_consumer,           /* Abilita il consumo del byte, e quindi prelievo del prossimo  */

    // Da FSM_RX (RX_CHECK) per stabilizzare il checksum
    input wire check_start,             /* Richiede la cattura/stabilità del checksum ricevuto          */

    // Verso parser_sunnynet_fsm
    output reg byte_pending,            /* Byte in attesa di essere elaborato, dentro rx_byte_reg       */
    output reg [8:0] byte_cnt,          /* Indice del prossimo byte da consumare, 0...511 (max 266)     */
    output reg [7:0] payload_length,    /* Lunghezza della sezione User Data (campo L del preambolo)    */
    output wire start_valid,            /* Preambolo (0x68, L, L, 0x68) riconosciuto correttamente      */
    output wire start_error,            /* Errore nel preambolo o incongruenza tra i due byte L         */
    output wire stop_valid,             /* Byte di stop coerente con il protocollo (0x16)               */
    output wire [8:0] payload_end,      /* Indice del primo byte del checksum                           */
    output wire [8:0] integrity_end,    /* Indice del byte di stop                                      */

    // Verso frame_buffer esterno
    output wire ext_buf_we,             /* Segnale di abilitazione di scrittura nel buffer              */
    output wire [8:0] ext_buf_addr,     /* Offset su dove scrivere nel buffer                           */
    output wire [7:0] ext_buf_data,     /* Byte da scrivere nel buffer                                  */

    // Verso generatore checksum esterno
    output wire cs_data_valid,          /* Il byte è valido per il calcolo del checksum                 */
    output wire [7:0] cs_data,          /* Byte sul quale calcolare il checksum                         */

    // Registro integrità interno
    output reg [15:0] rx_checksum       /* Checksum/integrità prelevato dalla trama ricevuta            */
);

    reg [7:0] rx_byte_reg;
    reg [7:0] cs_l_reg;     			/* CS_L ricevuto dall'inverte                                  	*/
    reg [7:0] cs_h_reg;     			/* CS_H ricevuto dall'inverter                                	*/
    
    /* Il consumo ha effetto solo se c'e' davvero un byte valido */
    wire byte_consume_ok = byte_consumer && byte_pending;
    
    /* Accetta un nuovo byte se il registro è libero oppure se viene liberato nello stesso ciclo */
    wire accept_new = rx_byte_valid && (!byte_pending || byte_consume_ok);
    
    // Registro di rx_byte e segnale di handshake byte_pending 
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            rx_byte_reg <= 8'd0;
            byte_pending <= 1'b0;
        end else if (count_clr) begin
            rx_byte_reg <= 8'd0;
            byte_pending <= 1'b0;
        end else begin
            if (accept_new) begin
                rx_byte_reg <= rx_byte;
                byte_pending <= 1'b1;
            end else if (byte_consume_ok) begin
                byte_pending <= 1'b0;
            end
        end
    end
    
    // Contatore byte di frame (0...511, di utili fino a 266)
    always @(posedge clk or posedge rst) begin
        if (rst) byte_cnt <= 9'd0;
        else if (count_clr) byte_cnt <= 9'd0;
        else if (count_en && byte_consume_ok) byte_cnt <= byte_cnt + 9'd1;
    end
    
    // Memorizzazione della lunghezza L
    always @(posedge clk or posedge rst) begin
        if (rst) payload_length <= 8'd0;
        else if (count_clr) payload_length <= 8'd0;
        else if (byte_consume_ok && byte_cnt == 9'd1) payload_length <= rx_byte_reg;
    end
    
    // Cattura CS_L e CS_H durante P_INTEGRITY in base alla lunghezza prevista
    // (Verificare bene bene la specifica per l'ordine e anche con crc_cs_gen e check)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            cs_l_reg <= 8'd0;
            cs_h_reg <= 8'd0;
        end else if (count_clr) begin
            cs_l_reg <= 8'd0;
            cs_h_reg <= 8'd0;
        end else if (byte_consume_ok) begin
            if (byte_cnt == payload_end) cs_l_reg <= rx_byte_reg;
            if (byte_cnt == integrity_end - 9'd1) cs_h_reg <= rx_byte_reg;
        end
    end
    
    // Registro di memorizzazione del CS ricevuto
    always @(posedge clk or posedge rst) begin
        if (rst) rx_checksum <= 16'd0;
        else if (count_clr) rx_checksum <= 16'd0;
        else if (check_start) rx_checksum <= {cs_h_reg, cs_l_reg};
    end
    
    // Calcolo indici del checksum e stop byte
    assign payload_end   = 9'd11 + {1'b0, payload_length};
    assign integrity_end = payload_end + 9'd2;
    
    // Interfaccia verso frame_buffer esterno
    assign ext_buf_we   = buffer_we && byte_consume_ok;
    assign ext_buf_addr = byte_cnt - 9'd4;
    assign ext_buf_data = rx_byte_reg;
    
    // Interfaccia verso CRC_CS gen
    assign cs_data_valid = cs_en && byte_consume_ok;
    assign cs_data       = rx_byte_reg;

    // Verifica del preambolo: start byte = 0x68 e le due L devono essere uguali
    // Appena start error si alza si va in P_S_ERROR, 
    // e quindi si potrebbe alzare start_valid dopo se 0x68 è l'ultimo byte, ma viene ignorato in ERROR
    assign start_valid = byte_pending && (byte_cnt == 9'd3) && (rx_byte_reg == 8'h68);
    assign start_error = byte_pending && (
                            (byte_cnt == 9'd0 && rx_byte_reg != 8'h68) ||           // start byte non è 0x68
                            (byte_cnt == 9'd2 && rx_byte_reg != payload_length) ||  // L non coincide
                            (byte_cnt == 9'd3 && rx_byte_reg != 8'h68)              // secondo start byte non è 0x68
                        );
    // Verifica del byte di stop
    assign stop_valid = byte_pending && (byte_cnt == integrity_end) && (rx_byte_reg == 8'h16);
endmodule