// Questo modulo implementa un pointer manager per la FIFO. 
// Abbiamo bisogno di due di questi moduli, uno per incrementare il puntatore in 
// lettura e l'altro per incrementare il puntatore in scrittura. 

module pointer_manager(
    input wire incr, // alto quando il puntatore deve essere incrementato. 
    input wire clear, // alto quando il puntatore deve essere riportato a zero. 
    input wire clk, rst, // segnali di controllo. 
    output wire [4:0] ptr // puntatore. Può essere al massimo 17 (dimensione pacchetto sunny net)
    );
    
    // Qui dentro abbiamo un contatore che usa come segnale di enable incr, e come clear l'omonimo segnale.
    // OutCount non è altro che ptr. 
    parametric_counter_max_with_clear #(.count_max(5'd17)) POINTER_COUNTER (.clk(clk), .rst(rst), .en(incr), .outCount(ptr));
     
endmodule
