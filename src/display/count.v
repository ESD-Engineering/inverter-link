`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/18/2026 12:13:49 PM
// Design Name: 
// Module Name: count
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


module count(
    input wire ref, cl, rs,
    output reg [1:0] sel 
    );

    always @(posedge cl) begin
        if (rs)
            sel <= 2'b00;
        else if (ref)
            sel <= sel + 1;
    end

endmodule
    
    

