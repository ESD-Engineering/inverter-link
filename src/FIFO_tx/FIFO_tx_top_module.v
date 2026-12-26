// Modulo top della FIFO in trasmissione.

module FIFO_tx_top_module(
    input wire clk, rst, 
    input wire flush, // segnale che porta la FIFO a una situazione iniziale. 
    input wire insert, // alto quando vogliamo scrivere. 
    input wire remove, // alto quando vogliamo leggere. 
    input wire [7:0] data_in, // dato in ingresso alla ram (eventualmente verrebbe scritto)
    output wire [7:0] d_out,  // dato in uscita (quello che leggiamo)
    output wire full, // alto quando la FIFO è piena. 
    output wire empty // alto quando la FIFO è vuota. 
    );
    
    // Definiamo i segnali interni della FSM. 
    wire test, incrWritePointer, incrReadPointer, clearWritePointer, clearReadPointer, we;
    
    // Istanziamo la FSM. 
    fifo_fsm_controller FIFO_TX_CONTROLLER (.clk(clk), .rst(rst), .flush(flush), 
                                            .insert(insert), .remove(remove), 
                                            .test(test), .full(full), 
                                            .empty(empty), .incrWritePointer(incrWritePointer), 
                                            .incrReadPointer(incrReadPointer), .clearWritePointer(clearWritePointer), 
                                            .clearReadPointer(clearReadPointer), .we(we));
                                            
    // Istanziamo il Datapath. 
    fifo_datapath FIFO_TX_DATAPATH (.incrWritePointer(incrWritePointer), .clearWritePointer(clearWritePointer), 
                                    .incrReadPointer(incrReadPointer), .clearReadPointer(clearReadPointer), .we(we),
                                    .clk(clk), .rst(rst), 
                                    .data_in(data_in), .d_out(d_out), 
                                    .test(test));
      
    
endmodule
