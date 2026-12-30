// In questo modulo implementiamo un RAM dual port identica a quella delle 
// slides. 

module ram_dual_port #(parameter ADDR_WIDTH=8, 
                                 DATA_WIDTH=8)
    (
    input wire clk, // clock di sistema 
    input wire ena, enb, wea, // segnali di controllo (abilitazione porta a, porta b, abilitazione alla scrittura)
    input wire [ADDR_WIDTH-1:0] addra, addrb, // indirizzi. 
    input wire [DATA_WIDTH-1:0] data_in, 
    output reg [DATA_WIDTH-1:0] data_out
    );
    
    // Istanziamo la ram in questo modo. 
    reg [DATA_WIDTH-1:0] ram [2**ADDR_WIDTH-1:0];
    
    // Logica della scrittura della RAM dual port (scriviamo solo nella porta A). 
    always @(posedge clk)
        begin
            if(ena==1'b1) begin
                if(wea==1'b1) ram[addra] <= data_in; 
            end
        end
    
    // Leggiamo solo dalla porta B.
    always @(posedge clk)
        if(enb==1'b1) data_out <= ram[addrb]; 
    
      
endmodule
