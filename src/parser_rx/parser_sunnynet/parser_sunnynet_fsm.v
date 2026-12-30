module parser_sunnynet_fsm(
	input wire clk, rst, 				// Segnali di sistema, clock a 100MHz (10ns Basys3)
	
	// Ingressi di controllo e sincronizzazione
	input wire rx_start,        		// Segnale di inizio trasmissione, ricevuto da FSM_CTRL
    input wire byte_pending,    		// Byte disponibile nel registro di ingresso rx_byte_reg
	input wire resp_timeout,    		// Timeout globale risposta dell'inverter
    input wire inter_byte,      		// Timeout tra un byte e l'altro (1.5*t_char da char timer)
	
	// Ingressi relativi all'interpretazione del frame
	input wire [8:0] byte_cnt,  		// Indice byte corrente, 0...511 (serve da 0 a 266 massimo per SunnyNet)
	//input wire [7:0] payload_length, 	// Lunghezza della sezione User Data (campo L)
	input wire [8:0] payload_end,       // Indice del primo byte successivo alla sezione User Data
	input wire [8:0] integrity_end,     // Indice del primo byte successivo alla sezione Checksum
	input wire start_valid,				// Indica che il preambolo è stato verificato correttamente
	input wire start_error,				// Indica un errore nella verifica del preambolo
	input wire stop_valid,				// Indica che il byte di stop è 0x16 come da protocollo
	
    // Uscite di Moore
    output wire count_en,       		// Abilita l'incremento del contatore byte_cnt
    output wire count_clr,      		// Clear del contatore
    output wire cs_en,         			// Abilita l'invio dei byte al checksum generator
    output wire buffer_we,      		// Abilita la scrittura del byte al buffer
    output wire byte_consumer,  		// Abilita il consumo del byte, e quindi prelevo del prossimo
    output wire frame_end,      		// Segnala fine interpretazione trama
    output wire error,          		// Errore generico durante l'interpretazione
    
    // Uscita di Mealy
    output wire start_ready     		// Uscita verso la FSM_RX: inizio convalidato
);

	//wire [8:0] payload_end;
	//wire [8:0] integrity_end;

	//assign payload_end  = 9'd11 + {1'b0, payload_length};
	//assign integrity_end = 9'd13 + {1'b0, payload_length};

	localparam [3:0] P_S_IDLE       = 4'd0,
                     P_S_START      = 4'd1,
                     P_S_WAIT       = 4'd2,
                     P_S_HEADER     = 4'd3,
                     P_S_PAYLOAD    = 4'd4,
                     P_S_INTEGRITY  = 4'd5,
					 P_S_END		= 4'd6,
                     P_S_DONE       = 4'd7,
                     P_S_ERROR      = 4'd8;
	
	// Registri per memorizzare stato corrente e successivo     
    reg [3:0] state, next_state;     
    
    // Registro di stato
    always @(posedge clk or posedge rst) begin
        if (rst) state <= P_S_IDLE;
        else state <= next_state;
    end
	
	// Logica combinatoria di transizione
    always @(state, rx_start, byte_pending, byte_cnt, payload_end, integrity_end, 
				start_valid, start_error, stop_valid, resp_timeout, inter_byte) begin
		case (state) 
			P_S_IDLE: begin
				if (rx_start) next_state = P_S_START;
				else next_state = P_S_IDLE;
			end
			
			P_S_START: begin
				if (resp_timeout || inter_byte) next_state = P_S_ERROR;
				else if (byte_pending && start_error) next_state = P_S_ERROR;
				else if (byte_pending && start_valid) next_state = P_S_WAIT;
				else next_state = P_S_START;
			end
			
			P_S_WAIT: begin
				if (resp_timeout || inter_byte) next_state = P_S_ERROR;
				else if (byte_pending && (byte_cnt < 9'd11) ) next_state = P_S_HEADER;
				else if (byte_pending && (byte_cnt >= 9'd11 && byte_cnt < payload_end) ) next_state = P_S_PAYLOAD;
				else if (byte_pending && (byte_cnt >= payload_end && byte_cnt < integrity_end) ) next_state = P_S_INTEGRITY;
				else if (byte_pending && (byte_cnt >= integrity_end) ) next_state = P_S_ERROR;
				else next_state = P_S_WAIT;
			end
			
			P_S_HEADER: begin
				next_state = P_S_WAIT;
			end
			
			P_S_PAYLOAD: begin
				next_state = P_S_WAIT;
			end
			
			P_S_INTEGRITY: begin
				if (byte_cnt == integrity_end - 9'd1) next_state = P_S_END;	// Manca ancora un byte del Checksum
				else next_state = P_S_WAIT;
			end
			
			P_S_END: begin
				if (resp_timeout || inter_byte) next_state = P_S_ERROR;
				else if (byte_pending && stop_valid) next_state = P_S_DONE;
				else if (byte_pending && (!stop_valid) ) next_state = P_S_ERROR;
				else next_state = P_S_END;
			end
			
			P_S_DONE: begin
				next_state = P_S_IDLE;
			end
			
			P_S_ERROR: begin
				next_state = P_S_IDLE;
			end
			
			default: next_state = P_S_IDLE;
		endcase
	end
	
	// Logica uscita di Mealy
    assign start_ready = (state == P_S_START) && byte_pending && start_valid;
    
    // Logica uscita di Moore
    reg [6:0] moore;
    assign {count_en, count_clr, cs_en, buffer_we, byte_consumer, frame_end, error} = moore;
	
	always @(state) begin
        case (state)        //  cnt_en | count_clr | cs_en | buf_we | byte_cons | frame_end | error 
            P_S_IDLE:      	moore = 7'b01_00_0_00;
            P_S_START:     	moore = 7'b10_00_1_00;
            P_S_WAIT:      	moore = 7'b00_00_0_00;
            P_S_HEADER:    	moore = 7'b10_11_1_00;
            P_S_PAYLOAD:   	moore = 7'b10_11_1_00;
            P_S_INTEGRITY: 	moore = 7'b10_00_1_00;
			P_S_END:	   	moore = 7'b10_00_1_00;
            P_S_DONE:      	moore = 7'b00_00_0_10;
            P_S_ERROR:     	moore = 7'b00_00_0_01;
            
            default:       	moore = 7'b00_00_0_00;
        endcase
    end

endmodule