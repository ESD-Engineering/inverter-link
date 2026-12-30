`timescale 1ns / 1ps

// Testbench della FIFO_tx.

module FIFO_tx_top_tb;

reg clk, rst, flush, insert, remove; 
reg[7:0] data_in; 
wire [7:0] d_out; 
wire full, empty; 

// Istanziamo il modulo. 
FIFO_tx_top_module DUT_FIFO_TX (.clk(clk), .rst(rst), .flush(flush), .insert(insert), .remove(remove), 
                                .data_in(data_in), .d_out(d_out), .full(full), .empty(empty));
                                
// Facciamo un clock con periodo di 10 ns. 
always 
    #5 clk=!clk; 

// Iniziamo il test. 
initial
    begin
        clk=1'b0; rst=1'b1; flush=1'b0; insert=1'b0; remove=1'b0; data_in=8'h65;
        #0.25 rst=1'b0; 
        
        // In teoria la FIFO deve rimanere vuota. 
        // Adesso possiamo iniziare a riempirla. 
        #20 @(negedge clk) insert=1'b1;  
        
        // Se lo lasciamo alto per due cicli di clock (20 unità di tempo) mi aspetto di trovare 
        // 2 volte data_in. Quindi: 
        #20 @(negedge clk) insert=1'b0; 
        
        // Adesso tenendo alto il segnale di read per due cicli di clock mi aspetto di leggere il dato 
        #20 @(negedge clk) remove=1'b1; 
        
        #200 $stop;   
    end
                              
endmodule
