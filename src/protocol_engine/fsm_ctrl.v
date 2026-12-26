module fsm_ctrl(
    input wire rst, clk,            // Reset asincrono attivo alto e clock di sistema (100MHz)

    // Ingressi
    input wire start_cmd,           // Comando esterno: avvia una nuova transazione (TX -> RX)
    input wire silence_ok,          // Dal timer t3.5: il bus è in silenzio da abbastanza tempo per trasmettere
    input wire turn_done,           // Dal timer di turnaround: transceiver stabilizzato dopo commutazione DE/nRE
    input wire tx_done,             // Da fsm_tx: trasmissione dell'intero frame terminata
    input wire rx_done,             // Da fsm_rx: gestione della ricezione terminata (ok o errore)

    // Uscite
    output wire de,                 // Driver Enable verso transceiver RS-485 (1 = TX attivo)
    output wire nre,                // Receiver Enable negato verso transceiver RS-485 (0 = RX attivo)
    output wire tx_start,           // Verso fsm_tx: impulso di avvio invio frame
    output wire rx_start,           // Verso fsm_rx: impulso di avvio ricezione risposta
    output wire turn_timer_en,      // Abilita il contatore di guardia turnaround negli stati TURN_TX e TURN_RX
    output wire busy                // Verso l'esterno: indica che una transazione è in corso
);

    localparam CTRL_IDLE      = 3'b000,
               CTRL_TURN_TX   = 3'b001,
               CTRL_START_TX  = 3'b010,
               CTRL_TX_ACTIVE = 3'b011,
               CTRL_TURN_RX   = 3'b100,
               CTRL_START_RX  = 3'b101,
               CTRL_RX_ACTIVE = 3'b110;

    reg [2:0] state, nxt_state;

    // Registro di stato
    always @(posedge clk or posedge rst) begin
        if (rst) state <= CTRL_IDLE;
        else state <= nxt_state;
    end

    // Logica combinatoria di cambio stato
    always @(state, start_cmd, silence_ok, turn_done, tx_done, rx_done) begin
        case (state)
            CTRL_IDLE: begin
                if (start_cmd && silence_ok) nxt_state = CTRL_TURN_TX;
                else nxt_state = CTRL_IDLE;
            end

            CTRL_TURN_TX: begin
                if (turn_done) nxt_state = CTRL_START_TX;
                else nxt_state = CTRL_TURN_TX;
            end

            CTRL_START_TX: begin
                nxt_state = CTRL_TX_ACTIVE;
            end

            CTRL_TX_ACTIVE: begin
                if (tx_done) nxt_state = CTRL_TURN_RX;
                else nxt_state = CTRL_TX_ACTIVE;
            end

            CTRL_TURN_RX: begin
                if (turn_done) nxt_state = CTRL_START_RX;
                else nxt_state = CTRL_TURN_RX;
            end

            CTRL_START_RX: begin
                nxt_state = CTRL_RX_ACTIVE;
            end

            CTRL_RX_ACTIVE: begin
                if (rx_done) nxt_state = CTRL_IDLE;
                else nxt_state = CTRL_RX_ACTIVE;
            end

            default: nxt_state = CTRL_IDLE;
        endcase
    end

    // Logica combinatoria delle uscite di Moore
    reg [5:0] moore;
    assign {de, nre, tx_start, rx_start, turn_timer_en, busy} = moore;

    always @(state) begin
        case (state)
            //              de  nre tx_s rx_s t_en busy
            CTRL_IDLE:      moore = 6'b01_00_00;    // Riposo: TX spento, RX spento
            CTRL_TURN_TX:   moore = 6'b11_00_11;    // Abilita TX, aspetta turnaround
            CTRL_START_TX:  moore = 6'b11_10_01;    // Impulso di 1 ciclo per avviare fsm_tx
            CTRL_TX_ACTIVE: moore = 6'b11_00_01;    // Attesa completamento fsm_tx (tx_start = 0!)
            CTRL_TURN_RX:   moore = 6'b00_00_11;    // Abilita RX, aspetta turnaround
            CTRL_START_RX:  moore = 6'b00_01_01;    // Impulso di 1 ciclo per avviare fsm_rx
            CTRL_RX_ACTIVE: moore = 6'b00_00_01;    // Attesa completamento fsm_rx (rx_start = 0!)

            default:        moore = 6'b01_00_00;
        endcase
    end

endmodule