module fsm_rx (
    input wire rst, clk,             // Reset asincrono attivo alto e clock di sistema (100MHz)

    // Ingressi di controllo
    input wire rx_start,             // Impulso di 1 ciclo da fsm_ctrl
    input wire rx_byte_valid,        // Impulso di 1 ciclo da uart_receiver (data_ready)
    input wire start_valid,          // Intestazione/indirizzo iniziale valido (parser_rx)
    input wire resp_timeout,         // Scaduta attesa prima risposta
    input wire buf_full,             // Frame buffer pieno
    input wire byte_timeout,         // Timeout intra-byte (1.5 * t_char)
    input wire frame_end,            // Fine trama raggiunta (dal parser_rx)
    input wire integrity_ok,         // Esito positivo verifica CRC/CS
    input wire integrity_err,        // Esito negativo verifica CRC/CS
    input wire flush_done,           // Azzeramento frame_buffer completato
    input wire payload_done,         // Loop di copia verso Memorie completato

    // Uscite di controllo
    output wire buf_wr,               // Uscita di Mealy: abilita scrittura nel frame_buffer
    output wire check_start,          // Moore: chiude calcolo CRC/CS e abilita confronto
    output wire buf_flush,            // Moore: azzera/svuota frame_buffer su errore
    output wire payload_rd,           // Moore: abilita lettura payload dal frame_buffer
    output wire mem_wr,               // Moore: abilita scrittura verso Memorie
    output wire rx_ok,                // Moore: ricezione valida
    output wire error,                // Moore: ricezione terminata con errore
    output wire rx_done               // Moore: fine gestione RX verso fsm_ctrl
);

    localparam [2:0] RX_IDLE       = 3'b000,
                     RX_WAIT_START = 3'b001,
                     RX_RECEIVE    = 3'b010,
                     RX_CHECK      = 3'b011,
                     RX_ERROR      = 3'b100,
                     RX_SUCCESS    = 3'b101;

    reg [2:0] state, nxt_state;

    always @(posedge clk or posedge rst) begin
        if (rst) state <= RX_IDLE;
        else state <= nxt_state;
    end

    // Logica combinatoria di cambio stato
    always @(state, rx_start, rx_byte_valid, start_valid, resp_timeout, buf_full, byte_timeout,
				frame_end, integrity_ok, integrity_err, flush_done, payload_done) begin

        case (state)
            RX_IDLE: begin
                if (rx_start) nxt_state = RX_WAIT_START;
                else nxt_state = RX_IDLE;
            end

            RX_WAIT_START: begin
                if (resp_timeout) nxt_state = RX_ERROR;
                else if (!rx_byte_valid) nxt_state = RX_WAIT_START;
                else if (!start_valid) nxt_state = RX_ERROR;
                else nxt_state = RX_RECEIVE;
            end

            RX_RECEIVE: begin
                if (frame_end) nxt_state = RX_CHECK;
                else if (buf_full || byte_timeout) nxt_state = RX_ERROR;
                else nxt_state = RX_RECEIVE;
            end

            RX_CHECK: begin
                if (integrity_ok) nxt_state = RX_SUCCESS;
                else if (integrity_err) nxt_state = RX_ERROR;
                else nxt_state = RX_CHECK;
            end

            RX_ERROR: begin
                if (flush_done) nxt_state = RX_IDLE;
                else nxt_state = RX_ERROR;
            end

            RX_SUCCESS: begin
                if (payload_done) nxt_state = RX_IDLE;
                else nxt_state = RX_SUCCESS;
            end

            default: nxt_state = RX_IDLE;
        endcase
    end

    // Uscita di Mealy: gating su primo byte valido e sui byte successivi
    assign buf_wr = ((state == RX_WAIT_START) && rx_byte_valid && start_valid) ||
						((state == RX_RECEIVE) && rx_byte_valid && !buf_full && (frame_end || !byte_timeout));

    // Uscite di Moore: {check_start, buf_flush, payload_rd, mem_wr, rx_ok, error, rx_done}
    reg [6:0] moore;
    assign {check_start, buf_flush, payload_rd, mem_wr, rx_ok, error, rx_done} = moore;

    always @(state) begin
        case (state)
            //                chk fl  rd  mw  ok  err done
            RX_IDLE:        moore = 7'b0_00_00_00;
            RX_WAIT_START:  moore = 7'b0_00_00_00;
            RX_RECEIVE:     moore = 7'b0_00_00_00;
            RX_CHECK:       moore = 7'b1_00_00_00;
            RX_ERROR:       moore = 7'b0_10_00_11;
            RX_SUCCESS:     moore = 7'b0_01_11_01;
            default:        moore = 7'b0_00_00_00;
        endcase
    end

endmodule