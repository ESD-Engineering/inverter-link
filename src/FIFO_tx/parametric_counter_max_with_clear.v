
module parametric_counter_max_with_clear #(parameter count_max=128) (
    input wire clk, rst, en, clear, 
    output reg [$clog2(count_max):0] outCount, 
    output wire hit_max
    );
    
    // contatore successivo. 
    reg [$clog2(count_max)-1:0] count_next;
    
    // Memorizzazione dello stato.
    always @(posedge clk, posedge rst)
        if(rst==1'b1) outCount <= {($clog2(count_max)){1'b0}};
        else outCount <= count_next; 
    
    // Contatore successivo. 
    always @(en, clear, outCount)
        if(clear==1'b1) count_next = {($clog2(count_max)){1'b0}};
        else if(en==1'b1 && outCount != count_max-1) count_next = outCount + 1'b1; 
        else count_next = outCount; 
      
    // Assengamo hit_max 
    assign hit_max = (outCount == count_max -1 && en==1'b1) ? 1'b1 : 1'b0; 
endmodule
