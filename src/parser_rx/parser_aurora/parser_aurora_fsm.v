module parser_aurora_fsm (
    input wire clk, rst,        // Segnali di sistema, clock a 100MHz (Basys3)
    input wire rx_start,        // Segnale di inizio trasmissione, ricevuto da FSM_CTRL
    input wire byte_pending,    // Byte disponibile nel registro di ingresso rx_byte_reg
    input wire [2:0] byte_cnt,  // Indice prossimo byte da consumare, 0...7
    input wire resp_timeout,    // Timeout globale risposta dell'inverter
    input wire inter_byte,      // Timeout tra un byte e l'altro (1.5*t_char da char timer)
    
    // Uscite di Moore
    output wire count_en,       // Abilita il conteggio dei byte
    output wire count_clr,      // Clear del contatore
    output wire crc_en,         // Abilita l'invio dei byte al crc generator
    output wire buffer_we,      // Abilita la scrittura del byte al buffer
    output wire byte_consumer,  // Abilita il consumo del byte, e quindi prelevo del prossimo
    output wire frame_end,      // Segnala fine interpretazione trama
    output wire error,          // Errore generico durante l'interpretazione
    
    // Uscita di Mealy
    output wire start_ready     // Uscita verso la FSM_RX
);

    localparam [2:0] P_A_IDLE       = 3'd0,
                     P_A_START      = 3'd1,
                     P_A_WAIT       = 3'd2,
                     P_A_HEADER     = 3'd3,
                     P_A_PAYLOAD    = 3'd4,
                     P_A_INTEGRITY  = 3'd5,
                     P_A_DONE       = 3'd6,
                     P_A_ERROR      = 3'd7;
     
    // Registri per memorizzare stato corrente e successivo     
    reg [2:0] state, next_state;     
    
    // Registro di stato
    always @(posedge clk or posedge rst) begin
        if (rst) state <= P_A_IDLE;
        else state <= next_state;
    end
    
    // Logica combinatoria di transizione
    always @(state, rx_start, byte_pending, byte_cnt, resp_timeout, inter_byte) begin
        case (state) 
            P_A_IDLE: begin
                if (rx_start) next_state = P_A_START;
                else next_state = P_A_IDLE;
            end
            
            P_A_START: begin
                if (resp_timeout) next_state = P_A_ERROR;
                else if (byte_pending) next_state = P_A_HEADER;
                else next_state = P_A_START;
            end
            
            P_A_WAIT: begin
                if (resp_timeout || inter_byte) next_state = P_A_ERROR;
                else if (byte_pending && byte_cnt < 3'd2) next_state = P_A_HEADER;
                else if (byte_pending && (byte_cnt >= 3'd2 && byte_cnt < 3'd6) ) next_state = P_A_PAYLOAD;
                else if (byte_pending && (byte_cnt >= 3'd6 && byte_cnt <= 3'd7) ) next_state = P_A_INTEGRITY;
                else next_state = P_A_WAIT;
            end
            
            P_A_HEADER: begin
                next_state = P_A_WAIT;
            end
            
            P_A_PAYLOAD: begin
                next_state = P_A_WAIT;
            end
            
            P_A_INTEGRITY: begin 
                if (byte_cnt == 3'd7) next_state = P_A_DONE;
                else next_state = P_A_WAIT;
            end
            
            P_A_DONE: begin
                next_state = P_A_IDLE;
            end
            
            P_A_ERROR: begin
                next_state = P_A_IDLE;
            end
            
            default: next_state = P_A_IDLE;
        endcase
    end
    
    // Logica uscita di Mealy
    assign start_ready = (state == P_A_START) && byte_pending;
    
    // Logica uscita di Moore
    reg [6:0] moore;
    assign {count_en, count_clr, crc_en, buffer_we, byte_consumer, frame_end, error} = moore;
    
    always @(state) begin
        case (state)     //  cnt_en | count_clr | crc_en | buf_we | byte_cons | frame_end | error 
            P_A_IDLE:      moore = 7'b01_00_0_00;
            P_A_START:     moore = 7'b00_00_0_00;
            P_A_WAIT:      moore = 7'b00_00_0_00;
            P_A_HEADER:    moore = 7'b10_11_1_00;
            P_A_PAYLOAD:   moore = 7'b10_11_1_00;
            P_A_INTEGRITY: moore = 7'b10_00_1_00;
            P_A_DONE:      moore = 7'b00_00_0_10;
            P_A_ERROR:     moore = 7'b00_00_0_01;
            
            default:       moore = 7'b00_00_0_00;
        endcase
    end

endmodule