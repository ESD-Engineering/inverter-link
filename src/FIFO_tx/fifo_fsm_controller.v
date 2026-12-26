// Modulo che implementa la macchina a stati per il controllo della 
// FIFO uguale a quello delle slides. 

module fifo_fsm_controller(
    input wire clk, rst, 
    input wire flush, // segnale che porta la FIFO a una situazione iniziale. 
    input wire insert, // alto quando vogliamo scrivere. 
    input wire remove, // alto quando vogliamo leggere. 
    input wire test, // alto quando i puntatori coincidono (gestiamo qui le casistiche)
    output reg full, // alto quando la FIFO è piena. 
    output reg empty, // alto quando la FIFO è vuota. 
    output reg incrWritePointer, // alto quando vogliamo scrivere.
    output reg incrReadPointer, // alto quando vogliamo leggere. 
    output reg clearWritePointer, 
    output reg clearReadPointer, 
    output reg we
    );
    
    
    // Definiamo dei parametri per gli stati.
    parameter IDLE=3'b000, 
              FLUSH=3'b001, 
              WRITE=3'b010, 
              FULL=3'b011, 
              READ=3'b100, 
              EMPTY=3'b101; 
    
    // Stato e stato successivo
    reg[2:0] state, state_next; 
    
    // Memorizzazione dello stato. 
    always @(posedge clk, posedge rst)
        if(rst==1'b1) state <= EMPTY; 
        else state <= state_next; 
        
    // Stato successivo. 
    always @(state, flush, insert, remove, test)
        case(state)
            EMPTY: if(flush==1'b1) state_next = FLUSH; 
                   else if(insert==1'b1) state_next=WRITE; 
                   else state_next = EMPTY;
            FLUSH: if(flush==1'b0 && insert==1'b0) state_next = EMPTY; 
                   else if (flush==1'b0 && insert==1'b1) state_next = WRITE; 
                   else state_next = FLUSH; 
            WRITE: if(flush==1'b1) state_next = FLUSH; 
                   else if(remove==1'b1) state_next = READ; 
                   else if(test==1'b1) state_next=FULL; 
                   else if(insert==1'b0) state_next=IDLE; 
                   else state_next = WRITE; 
             FULL: if(flush==1'b1) state_next = FLUSH; 
                   else if(remove==1'b1) state_next=READ; 
                   else state_next = FULL; 
             READ: if(flush==1'b1) state_next=FLUSH; 
                   else if(insert==1'b1) state_next = WRITE; 
                   else if(test==1'b1) state_next = EMPTY; 
                   else if(remove==1'b1) state_next = READ; 
                   else state_next = IDLE; 
             IDLE: if(flush==1'b1) state_next = FLUSH; 
                   else if(insert==1'b1) state_next=WRITE; 
                   else if(remove==1'b1) state_next=READ; 
                   else state_next = IDLE; 
             default: state_next = EMPTY;   
         endcase
         
    // Tabella delle uscite.
    always @(state, flush, insert, remove, test) begin
        case(state)
            EMPTY: begin
                empty = 1'b1;
                full = 1'b0;
                incrWritePointer = insert;
                incrReadPointer = 1'b0;
                clearWritePointer = 1'b0;
                clearReadPointer = 1'b0;
                we = insert;
            end
            FLUSH: begin
                empty = 1'b1;
                clearWritePointer = 1'b1;
                clearReadPointer = 1'b1;
                full = 1'b0;
                incrWritePointer = 1'b0;
                incrReadPointer = 1'b0;
                we = 1'b0;
            end    
            WRITE: begin
                incrWritePointer = insert;
                we = insert;
                full = 1'b0;
                empty = 1'b0;
                incrReadPointer = 1'b0;
                clearWritePointer = 1'b0;
                clearReadPointer = 1'b0;
            end
            READ: begin
                incrReadPointer = remove;
                full = 1'b0;
                empty = 1'b0;
                incrWritePointer = 1'b0;
                clearWritePointer = 1'b0;
                clearReadPointer = 1'b0;
                we = 1'b0;
            end    
            FULL: begin
                full = 1'b1;
                empty = 1'b0;
                incrWritePointer = 1'b0;
                incrReadPointer = remove;
                clearWritePointer = 1'b0;
                clearReadPointer = 1'b0;
                we = 1'b0;
            end
            IDLE: begin
                full = 1'b0;
                empty = 1'b0;
                incrWritePointer = insert;
                incrReadPointer = remove;
                clearWritePointer = 1'b0;
                clearReadPointer = 1'b0;
                we = insert;
            end    
            default: begin
                full = 1'b0;
                empty = 1'b1;
                incrWritePointer = 1'b0;
                incrReadPointer = 1'b0;
                clearWritePointer = 1'b0;
                clearReadPointer = 1'b0;
                we = 1'b0;
            end
        endcase
    end
         
endmodule
