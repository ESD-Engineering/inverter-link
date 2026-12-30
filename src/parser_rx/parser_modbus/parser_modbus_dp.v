/* Il datapath del parser (Modbus) avrà un registro di ingresso,
un contatore di frame,
interfaccia verso il buffer,
registri di integrità in uscita per il crc
*/

/* ATTENZIONE: questo modulo funziona se e solo se la lunghezza è nota (expected_length = 7 o 9 byte) */
/* Forse è meglio inserirlo in un registro, evitando quindi di modificarlo per tutta la durata		  */

module parser_modbus_dp(
    input wire clk, rst,            	/* Segnali di sistema, clock a 100MHz                           */
    input wire rx_byte_valid,       	/* Nuovo byte pronto dalla UART_RX                              */
    input wire [7:0] rx_byte,       	/* Byte ricevuto dalla UART                                     */
    input wire [3:0] expected_length,	/* Lunghezza prevista della risposta: 7 oppure 9 byte			*/
    
    // Segnali da parser_modbus_fsm
    input wire count_en,            	/* Abilita il conteggio dei byte                                */
    input wire count_clr,           	/* Clear del contatore                                          */
    input wire crc_en,              	/* Abilita l'invio dei byte al crc generator                    */
    input wire buffer_we,           	/* Abilita la scrittura del byte al buffer                      */
    input wire byte_consumer,       	/* Abilita il consumo del byte, e quindi prelevo del prossimo   */
    
    // Da FSM_RX (RX_CHECK) per stabilizzare il CRC
    input wire check_start,         	/* Richiede l'inizio del modulo di check crc                    */
    
    // Verso parser_modbus_fsm
    output reg byte_pending,        	/* Byte in attesa di essere elaborato, dentro rx_byte_reg       */
    output reg [3:0] byte_cnt,      	/* Indice del prossimo byte da consumare, 0...9                 */
    
    // Verso frame_buffer esterno
    output wire ext_buf_we,         	/* Segnali di abilitazione di scrittura nel buffer              */
    output wire [3:0] ext_buf_addr, 	/* Offset su dove scrivere nel buffer                           */
    output wire [7:0] ext_buf_data, 	/* Byte da scrivere nel buffer                                  */
    
    // Verso modulo CRC esterno e registri integrità interni
    output wire crc_data_valid,     	/* Il byte è valido per il calcolo del crc                      */
    output wire [7:0] crc_data,     	/* Byte sul quale calcolare il crc                              */
    output reg [15:0] rx_crc        	/* CRC prelevato dalla trama ricevuta                           */
);

	reg [7:0] rx_byte_reg;
	reg [7:0] crc_l_reg;     			/* CRC_L ricevuto dall'inverte                                  */
    reg [7:0] crc_h_reg;     			/* CRRC_H ricevuto dall'inverter                                */
    
    /* Guardia: il consumo ha effetto solo se c'e' davvero un byte valido in attesa */
    wire byte_consume_ok = byte_consumer && byte_pending;

    /* Accetta un nuovo byte se il registro e' libero oppure se viene liberato nello stesso ciclo */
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
    
    // Contatore byte di frame (0...15)
    always @(posedge clk or posedge rst) begin
        if (rst) byte_cnt <= 4'd0;
        else if (count_clr) byte_cnt <= 4'd0;
        else if (count_en && byte_consume_ok) byte_cnt <= byte_cnt + 4'd1;
    end
    
    // Cattura CRC_L e CRC_H durante P_INTEGRITY in base alla lunghezza prevista
    // (Verificare bene bene la specifica per l'ordine e anche con crc_gen e check)
    always @(posedge clk or posedge rst) begin
        if (rst) begin
            crc_l_reg <= 8'd0;
            crc_h_reg <= 8'd0;
        end else if (count_clr) begin
            crc_l_reg <= 8'd0;
            crc_h_reg <= 8'd0;
        end else if (byte_consume_ok) begin
            if (byte_cnt == expected_length - 4'd2) crc_l_reg <= rx_byte_reg;
            if (byte_cnt == expected_length - 4'd1) crc_h_reg <= rx_byte_reg;
        end
    end
    
    // Registro di memorizzazione del CRC ricevuto
    always @(posedge clk or posedge rst) begin
        if (rst) rx_crc <= 16'd0;
        else if (check_start) rx_crc <= {crc_h_reg, crc_l_reg};
    end
    
    // Interfaccia verso frame_buffer esterno
    assign ext_buf_we   = buffer_we && byte_consume_ok;
    assign ext_buf_addr = byte_cnt;
    assign ext_buf_data = rx_byte_reg;
    
    // Interfaccia verso CRC gen
    assign crc_data_valid = crc_en && byte_consume_ok;
    assign crc_data       = rx_byte_reg;
endmodule