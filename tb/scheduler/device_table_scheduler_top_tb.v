`timescale 1ns / 1ps

module device_table_scheduler_top_tb;

// Ingressi del sistema. 
reg clk, rst, table_ok, cycle_done;
reg [47:0] device_table_word;

// Uscite. 
wire [7:0] byte_out; 
wire [6:0] addr; 
wire read_word, write_fifo, start_query, start_crc_or_cs; 

// Istanziamo il sistema.
device_table_scheduler_top_module DUT_DEVICE_TABLE_SCHEDULER (.clk(clk), .rst(rst), .table_ok(table_ok), 
                                                              .cycle_done(cycle_done),
                                                              .device_table_word(device_table_word), .byte_out(byte_out), 
                                                              .addr(addr), .read_word(read_word), .write_fifo(write_fifo), 
                                                              .start_query(start_query), .start_crc_or_cs(start_crc_or_cs));
                                                              
                                                              
// Clock con un periodo di 10 nanosecondi. 
always 
    #5 clk = !clk; 

// Iniziamo il test. 
initial 
    begin
        // Per motivi di semplicità, lasciamo alcuni segnali sempre a uno, in quanto il loro comportamento 
        // è determinato esclusivamente alla temporizzazione di altri sistemi. Servono solo per far aspettare le 
        // macchine a stati un numero N di cicli di clock, quindi ai fini di questo test ci basta che aspettino anche
        // un solo ciclo.  
        clk=1'b0; rst=1'b1; table_ok = 1'b1; cycle_done = 1'b0; 
        
        device_table_word = 48'h650005031026; 
        
        // Abbassiamo il reset. 
        #0.25 @(negedge clk) rst=1'b0; 
        
        // Alziamolo qua 
        #710 @(negedge clk) cycle_done = 1'b1;
        #10 @(negedge clk) cycle_done = 1'b0;  
        
    end 

endmodule
