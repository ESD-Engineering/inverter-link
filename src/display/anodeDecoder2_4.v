`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/18/2026 12:18:54 PM
// Design Name: 
// Module Name: anodeDecoder2_4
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


module anodeDecoder2_4(
    input wire s1, s2,
    output reg AN0, AN1, AN2, AN3
    );
    
    always @(s1, s2) begin
        case({s1, s2}) 
            2'b 00: begin AN0=0; AN1=1; AN2=1; AN3=1; end
            2'b 01: begin AN0=1; AN1=0; AN2=1; AN3=1; end
            2'b 10: begin AN0=1; AN1=1; AN2=0; AN3=1; end 
            2'b 11: begin AN0=1; AN1=1; AN2=1; AN3=0; end
            default: begin AN0=1; AN1=1; AN2=1; AN3=1; end
        endcase
    end
    
endmodule
