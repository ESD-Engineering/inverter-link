// Questo modulo implementa il datapath di una FIFO composta dai seguenti moduli: 
// 1) pointer_manager per il puntatore in scrittura. 
// 2) pointer_manager pe il puntatore in lettura, 
// 3) check per controllare se i puntatore in lettura e scrittura coincidono (una riga)
// 4) ram dual port. 

module fifo_datapath(
    input wire incrWritePointer, // alto quando si vuole fare una scrittura (incrementare il puntatore in scrittura)
    input wire clearWritePointer, // alto quando vogliamo riposizionare il puntatore in scrittura. 
    input wire incrReadPointer, // alto quando vogliamo fare una lettura. 
    input wire clearReadPointer, // alto quando vogliamo riposizionare il puntatore in lettura. 
    input wire clk, rst, // segnali di controllo. 
    input wire [7:0] data_in, // dato in ingresso alla ram (eventualmente verrebbe scritto)
    input wire we, // segnale di abilitazione alla scrittura
    output wire [7:0] d_out, // dato in uscita (quello che leggiamo)
    output wire test // alto quando i puntatori di lettura e scrittura coincidono (il motivo dipende dai casi e va gestito)
    );
    
    // Istanziamo i due pointer manager
    
    // 1) pointer manager in scrittura. 
    wire [4:0] writePointer; // puntatore in scrittura. 
    pointer_manager WRITE_POINTER_MANAGER (.incr(incrWritePointer), .clear(clearWritePointer), 
                                           .clk(clk), .rst(rst), .ptr(writePointer));
    
    // 2) pointer manager in lettura. 
    wire [4:0] readPointer; 
    pointer_manager READ_POINTER_MANAGER (.incr(incrReadPointer), .clear(clearReadPointer), 
                                          .clk(clk), .rst(rst), .ptr(readPointer));
                                          
    // Ora possiamo fare il check per assegnare il segnale test. 
    assign test = (writePointer==readPointer) ? 1'b1 : 1'b0; 
    
    // Adesso possiamo istanziare la nostra RAM dual port (non sono ancora sicuro delle dimensioni). 
    ram_dual_port #(.ADDR_WIDTH(3), .DATA_WIDTH(8)) FIFO_TX_RAM (.clk(clk), .ena(incrWritePointer), 
                                                                   .enb(incrReadPointer), .wea(we), 
                                                                   .addra(writePointer), .addrb(readPointer), 
                                                                   .data_in(data_in), .data_out(d_out));   
    
endmodule
