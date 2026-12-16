`timescale 1ns / 1ps

module fsm_tx(
    input wire rst, clk,            // Reset asincrono attivo alto e clock di sistema

    // Ingressi
    input wire tx_start,            // Da fsm_ctrl (stato TX_ACTIVE): avvia la trasmissione del frame
    input wire byte_ready,          // Dal buffer/builder TX: il prossimo byte da inviare è valido
    input wire uart_tx_done,        // Da uart_transmitter: impulso di fine invio del singolo byte
    input wire frame_builded,       // Indica che è stato trasmesso l'ultimo byte del frame

    // Uscite
    output wire req,                // Richiede il prossimo byte al blocco che costruisce il frame / FIFO TX
    output wire start,              // Verso uart_transmitter (tx_start): avvia l'invio seriale del byte
    output wire tx_done             // Verso fsm_ctrl: indica la fine della trasmissione dell'intero frame
    );
    
    localparam TX_IDLE          = 3'b000,
               TX_PREPARE_BYTE  = 3'b001,
               TX_SEND_BYTE     = 3'b010,
               TX_WAIT_TX_DONE  = 3'b011,
               TX_NEXT_BYTE     = 3'b100,
               TX_COMPLETE      = 3'b101;
                   
    reg [2:0] state, nxt_state;
    
    always @(posedge clk or posedge rst) begin
        if (rst) state <= TX_IDLE;
        else state <= nxt_state;
    end
    
    // Logica combinatoria di cambio stato
    always @(state, tx_start, byte_ready, uart_tx_done, frame_builded) begin
        case (state)
            TX_IDLE: begin
                if (tx_start) nxt_state = TX_PREPARE_BYTE;
                else nxt_state = TX_IDLE;
            end
            
            TX_PREPARE_BYTE: begin
                if (byte_ready) nxt_state = TX_SEND_BYTE;
                else nxt_state = TX_PREPARE_BYTE;
            end
            
            TX_SEND_BYTE: begin
                nxt_state = TX_WAIT_TX_DONE;
            end
            
            TX_WAIT_TX_DONE: begin
                if (uart_tx_done) nxt_state = TX_NEXT_BYTE;
                else nxt_state = TX_WAIT_TX_DONE;
            end
            
            TX_NEXT_BYTE: begin
                if (frame_builded) nxt_state = TX_COMPLETE;
                else nxt_state = TX_PREPARE_BYTE;
            end
            
            TX_COMPLETE: begin
                nxt_state = TX_IDLE;
            end
            
            default: nxt_state = TX_IDLE;
        endcase
    end
   
    // Logica combinatoria delle uscite di Moore
    reg [2:0] moore;
    assign {req, start, tx_done} = moore;
    
    always @(state) begin
        case (state)
            //                      req st  done
            TX_IDLE:            moore = 3'b000;       // Riposo: tutte le uscite a 0
            TX_PREPARE_BYTE:    moore = 3'b100;       // Richiede il prossimo byte al buffer/builder TX
            TX_SEND_BYTE:       moore = 3'b010;       // Avvia l'invio seriale verso uart_transmitter
            TX_WAIT_TX_DONE:    moore = 3'b000;       // Attesa fine trasmissione singolo byte
            TX_NEXT_BYTE:       moore = 3'b000;       // Verifica se il frame è concluso o se c'è un altro byte
            TX_COMPLETE:        moore = 3'b001;       // Segnala a fsm_ctrl la fine della trasmissione
            
            default:            moore = 3'b000;
        endcase
    end

endmodule
