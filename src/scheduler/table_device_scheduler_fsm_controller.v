// Questo modulo implementa una fsm per lo scheduler della tabella dei dispositivi.

module table_device_scheduler_fsm_controller(
    input wire clk, rst, 
    input wire table_ok, // alto quando la tabella dei dispositivi è stata scritta correttaente dal PC
    input wire cycle_done, // alto quando è stato concluso un ciclo di interrogazione (trasmissione - ricezione)
    input wire all_read, // alto quando siamo arrivati all'ultima riga della tabella dei dispositivi. 
    output reg en_addr_counter, // segnale che abilita il contatore delle righe (passa alla riga successiva)
    output reg read_word, // alto quando vogliamo leggere una parola di memoria (puntata dal contatore delle righe).
    output reg clear_counter_addr, // pulisce il contatore delle righe
    output reg start_query, // verso un altro sistema, alto quando vogliamo iniziare il ciclo di interrogazione, 
    output reg start_building // verso elaborate word, alto quando vogliamo un nuovo byte.  
    );
    
    // Definiamo dei parametri per gli stati. 
    parameter IDLE=3'b000, FETCH=3'b001, START_CYCLE=3'b010, WAIT_ANSWER = 3'b011, FINISHED=3'b100; 
    
    // Definiamo stato e stato successivo. 
    reg [2:0] state, state_next; 
    
    // Memorizzazione dello stato. 
    always @(posedge clk, posedge rst)
        if(rst==1'b1) state <= IDLE; 
        else state <= state_next; 
        
    // Stato successivo. 
    always @(state, table_ok, cycle_done, all_read)
        case(state)
            IDLE : if(table_ok==1'b1) state_next=FETCH; 
                   else state_next=IDLE; 
            FETCH: state_next=START_CYCLE; 
            START_CYCLE: state_next = WAIT_ANSWER; // ci basta alzare start_bulding per un solo ciclo di clock.
            WAIT_ANSWER: if(all_read==1'b1) state_next = FINISHED; 
                         else if(cycle_done==1'b1 && all_read==1'b0) state_next=FETCH; 
                         else state_next = WAIT_ANSWER;   
            FINISHED: if(table_ok==1'b0) state_next = IDLE; 
                      else state_next = FETCH; 
            default: state_next=IDLE; 
        endcase
    
    // Tabella delle uscite
    always @(state)
        case(state)
            IDLE: begin 
                    en_addr_counter=1'b0; read_word=1'b0;
                    clear_counter_addr=1'b1;
                    start_query=1'b0; start_building=1'b0; 
                  end
            FETCH: begin
                        en_addr_counter=1'b1; read_word=1'b1;
                        clear_counter_addr=1'b0; 
                        start_query=1'b0; start_building=1'b0; 
                   end
            START_CYCLE: begin 
                            en_addr_counter=1'b0; read_word=1'b1; 
                            clear_counter_addr=1'b0; 
                            start_query=1'b1; start_building=1'b1; 
                          end
            WAIT_ANSWER: begin 
                            en_addr_counter=1'b0; read_word=1'b1; 
                            clear_counter_addr=1'b0; 
                            start_query=1'b1; start_building=1'b0; 
                          end
            FINISHED: begin
                            en_addr_counter=1'b0; read_word=1'b0; 
                            clear_counter_addr=1'b1; 
                            start_query=1'b0; start_building=1'b0;
                      end
            default: begin 
                        en_addr_counter=1'b0; read_word=1'b0;
                        clear_counter_addr=1'b1;
                        start_query=1'b0; start_building=1'b0; 
                      end 
            endcase  
                  
endmodule
