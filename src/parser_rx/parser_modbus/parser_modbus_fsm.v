/* ATTENZIONE: questo modulo funziona se e solo se la lunghezza è nota (expected_length = 7 o 9 byte) */

module parser_modbus_fsm(
	input wire clk, rst,        		// Segnali di sistema, clock a 100MHz (Basys3)
    input wire rx_start,        		// Segnale di inizio trasmissione, ricevuto da FSM_CTRL
    input wire byte_pending,    		// Byte disponibile nel registro di ingresso rx_byte_reg
    input wire [3:0] byte_cnt,  		// Indice byte corrente, 0...15 (serve da 0 a 9 massimo per Modbus RTU)
	input wire [3:0] expected_length, 	// Attesa prevista dalla trama: 7 o 9 byte totali
    input wire resp_timeout,    		// Timeout globale risposta dell'inverter
    input wire inter_byte,      		// Timeout tra un byte e l'altro (1.5*t_char da char timer)
	input wire inter_frame,     		// hit_3_5char: silenzio fine trama, nonché tra una trama e l'altra
    
    // Uscite di Moore
    output wire count_en,       		// Abilita il conteggio dei byte
    output wire count_clr,      		// Clear del contatore
    output wire crc_en,         		// Abilita l'invio dei byte al crc generator
    output wire buffer_we,      		// Abilita la scrittura del byte al buffer
    output wire byte_consumer,  		// Abilita il consumo del byte, e quindi prelevo del prossimo
    output wire frame_end,      		// Segnala fine interpretazione trama
    output wire error,          		// Errore generico durante l'interpretazione
    
    // Uscita di Mealy
    output wire start_ready     		// Uscita verso la FSM_RX
);

    localparam [3:0] P_M_IDLE       = 4'd0,
                     P_M_START      = 4'd1,
                     P_M_WAIT       = 4'd2,
                     P_M_HEADER     = 4'd3,
                     P_M_PAYLOAD    = 4'd4,
                     P_M_INTEGRITY  = 4'd5,
					 P_M_END		= 4'd6,
                     P_M_DONE       = 4'd7,
                     P_M_ERROR      = 4'd8;
	
	// Registri per memorizzare stato corrente e successivo     
    reg [3:0] state, next_state;     
    
    // Registro di stato
    always @(posedge clk or posedge rst) begin
        if (rst) state <= P_M_IDLE;
        else state <= next_state;
    end
	
	// Logica combinatoria di transizione
    always @(state, rx_start, byte_pending, byte_cnt, expected_length, resp_timeout, inter_byte, inter_frame) begin
		case (state) 
			P_M_IDLE: begin
				if (rx_start) next_state = P_M_START;
				else next_state = P_M_IDLE;
			end
			
			P_M_START: begin
				if (resp_timeout) next_state = P_M_ERROR;
				else if (byte_pending) next_state = P_M_HEADER;
				else next_state = P_M_START;
			end
			
			P_M_WAIT: begin
				if (resp_timeout || inter_byte) next_state = P_M_ERROR;
				else if (byte_pending && (byte_cnt < 4'd3) ) next_state = P_M_HEADER;
				else if (byte_pending && (byte_cnt >= 4'd3 && byte_cnt < expected_length - 4'd2) ) next_state = P_M_PAYLOAD;
				else if (byte_pending && (byte_cnt >= expected_length - 4'd2 && byte_cnt < expected_length) ) next_state = P_M_INTEGRITY;
				else if (byte_pending && (byte_cnt >= expected_length) ) next_state = P_M_ERROR;
				else next_state = P_M_WAIT;
			end
			
			P_M_HEADER: begin
				next_state = P_M_WAIT;
			end
			
			P_M_PAYLOAD: begin
				next_state = P_M_WAIT;
			end
			
			P_M_INTEGRITY: begin
				if (byte_cnt == expected_length - 4'd1) next_state = P_M_END;
				else next_state = P_M_WAIT;
			end
			
			P_M_END: begin
				if (byte_pending) next_state = P_M_DONE;
				else if (inter_frame) next_state = P_M_ERROR;
				else next_state = P_M_END;
			end
			
			P_M_DONE: begin
				next_state = P_M_IDLE;
			end
			
			P_M_ERROR: begin
				next_state = P_M_IDLE;
			end
			
			default: next_state = P_M_IDLE;
		endcase
	end
	
	// Logica uscita di Mealy
    assign start_ready = (state == P_M_START) && byte_pending;
    
    // Logica uscita di Moore
    reg [6:0] moore;
    assign {count_en, count_clr, crc_en, buffer_we, byte_consumer, frame_end, error} = moore;
	
	always @(state) begin
        case (state)        //  cnt_en | count_clr | crc_en | buf_we | byte_cons | frame_end | error 
            P_M_IDLE:      	moore = 7'b01_00_0_00;
            P_M_START:     	moore = 7'b00_00_0_00;
            P_M_WAIT:      	moore = 7'b00_00_0_00;
            P_M_HEADER:    	moore = 7'b10_11_1_00;
            P_M_PAYLOAD:   	moore = 7'b10_11_1_00;
            P_M_INTEGRITY: 	moore = 7'b10_00_1_00;
			P_M_END:	   	moore = 7'b00_00_0_00;
            P_M_DONE:      	moore = 7'b00_00_0_10;
            P_M_ERROR:     	moore = 7'b00_00_0_01;
            
            default:       	moore = 7'b00_00_0_00;
        endcase
    end
endmodule