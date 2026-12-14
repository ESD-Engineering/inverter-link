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


module counter_max #(parameter count_max = 32)(
    input wire clk, rst, en, 
    output wire hit
    );
    
    reg [$clog2(count_max)-1:0] count, count_next; 
    
    always @(posedge clk, posedge rst)
        if(rst==1'b1) count <= {$clog2(count_max){1'b0}}; 
        else count <= count_next; 
    
     always @(en, count)
        if(count == count_max - 1) count_next = {$clog2(count_max){1'b0}}; 
        else if(en==1'b1) count_next = count + 1'b1; 
        else count_next = count; 
        
     assign  hit = count == count_max - 1 ? 1'b1 : 1'b0; 
endmodule
