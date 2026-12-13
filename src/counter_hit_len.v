`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.12.2026 10:43:27
// Design Name: 
// Module Name: counter_max
// Project Name: 
// Target Devices: 
// Tool Versions: 
// Description: 
// 
// Dependencies: 
// 
// Revision:
// Revision 0.01 - File Created
// Additional Comments:
// 
//////////////////////////////////////////////////////////////////////////////////


module counter_hit_len (
    input wire clk, rst, en, clear, reg_count_is_2, // L'ultimo segnale dipende da quanti registri modbus occupa la grandezza che stiamo leggendo. 
    input wire [1:0] sel_protocol,  
    output wire hit
    );
    
    reg [3:0] count, count_next; 
    
    always @(posedge clk, posedge rst)
        if(rst==1'b1) count <= 4'b0; 
        else count <= count_next; 
    
     always @(en, count, clear)
        if(clear==1'b1) count_next = 4'b0; 
        else if(en==1'b1) count_next = count + 1'b1; 
        else count_next = count; 
     
     // Logica per alzare l'uscita hit.
     reg [3:0] target_len; 
     always@(sel_protocol, reg_count_is_2)
        casex(sel_protocol)
            2'b00: target_len = 4'd6; // Modbus TX (sempre 6 byte)
            2'b01: target_len = (reg_count_is_2) ? 4'd7 : 4'd5; // Modbus RX (5 o 7 byte)
            2'b10: target_len = 4'd8; // Aurora TX (sempre 8 byte)
            2'b11: target_len = 4'd6; // Aurora RX (sempre 6 byte)
            default: target_len = 4'bxxxx; 
    endcase 
    
    assign hit = (count==target_len) ? 1'b1 : 1'b0; 
        
endmodule
