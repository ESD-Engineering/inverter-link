`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/18/2026 12:02:19 PM
// Design Name: 
// Module Name: driver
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


module driver(
    input wire [3:0] in,
    output reg CA, CB, CC, CD, CE, CF, CG
);
    
    always @(in) begin 
        case (in)
            4'b0000: begin CA=0; CB=0; CC=0; CD=0; CE=0; CF=0; CG=1; end // 0
            4'b0001: begin CA=1; CB=0; CC=0; CD=1; CE=1; CF=1; CG=1; end // 1
            4'b0010: begin CA=0; CB=0; CC=1; CD=0; CE=0; CF=1; CG=0; end // 2
            4'b0011: begin CA=0; CB=0; CC=0; CD=0; CE=1; CF=1; CG=0; end // 3
            4'b0100: begin CA=1; CB=0; CC=0; CD=1; CE=1; CF=0; CG=0; end // 4
            4'b0101: begin CA=0; CB=1; CC=0; CD=0; CE=1; CF=0; CG=0; end // 5
            4'b0110: begin CA=0; CB=1; CC=0; CD=0; CE=0; CF=0; CG=0; end // 6
            4'b0111: begin CA=0; CB=0; CC=0; CD=1; CE=1; CF=1; CG=1; end // 7
            4'b1000: begin CA=0; CB=0; CC=0; CD=0; CE=0; CF=0; CG=0; end // 8
            4'b1001: begin CA=0; CB=0; CC=0; CD=0; CE=1; CF=0; CG=0; end // 9
            4'b1010: begin CA=0; CB=0; CC=0; CD=1; CE=0; CF=0; CG=0; end // A
            4'b1011: begin CA=1; CB=1; CC=0; CD=0; CE=0; CF=0; CG=0; end // b
            4'b1100: begin CA=0; CB=1; CC=1; CD=0; CE=0; CF=0; CG=1; end // C
            4'b1101: begin CA=1; CB=0; CC=0; CD=0; CE=0; CF=1; CG=0; end // d
            4'b1110: begin CA=0; CB=1; CC=1; CD=0; CE=0; CF=0; CG=0; end // E
            4'b1111: begin CA=0; CB=1; CC=1; CD=1; CE=0; CF=0; CG=0; end // F
            default: begin CA=1; CB=1; CC=1; CD=1; CE=1; CF=1; CG=1; end // Spento
        endcase
    end
    
endmodule
