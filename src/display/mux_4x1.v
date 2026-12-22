`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/18/2026 12:30:21 PM
// Design Name: 
// Module Name: mux_4x1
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


module mux_4x1(
    input wire [3:0] s0,
    input wire [3:0] s1,
    input wire [3:0] s2,
    input wire [3:0] s3,
    input wire [1:0] selIN,
    
    output wire [3:0] uscMux
    );
    
    wire [3:0] Cout, Cout1;
    genvar i;
    
    for(i = 0; i < 4; i = i + 1) begin
        mux DUT_MUX_ab(.sel(selIN[0]), .a(s0[i]), .b(s1[i]), .out(Cout[i]));
        mux DUT_MUX_cd(.sel(selIN[0]), .a(s2[i]), .b(s3[i]), .out(Cout1[i]));
        mux DUT_MUX(.sel(selIN[1]), .a(Cout[i]), .b(Cout1[i]), .out(uscMux[i]));
    end
    
endmodule
