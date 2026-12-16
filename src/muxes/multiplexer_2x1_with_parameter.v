`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11.12.2026 10:17:14
// Design Name: 
// Module Name: mux_parametrico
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


module multiplexer_2x1_with_parameter #(parameter n_bit=32)(
    input wire [(n_bit-1):0] in1, in2,
    input wire sel, 
    output wire [(n_bit-1):0] outIn
    );
    
    assign outIn = sel==1'b1 ? in1 : in2; 
endmodule
