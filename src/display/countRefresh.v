`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 11/19/2026 11:21:33 AM
// Design Name: 
// Module Name: countRefresh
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


module countRefresh #(
    parameter MAX_COUNT = 500000 - 1  // 10 ms con CLK a 100 MHz
)(
    input  wire CLK,
    input  wire RST,
    output reg  REFRESH
);

    reg [19:0] count; // 20 bit sufficienti per contare fino a 999.999

    always @(posedge CLK) begin
        if (RST) begin
            count   <= 20'd0;
            REFRESH <= 1'b0;
        end
        else if (count == MAX_COUNT) begin
            count   <= 20'd0;
            REFRESH <= 1'b1; // Impulso alto per 1 ciclo di CLK ogni 10 ms
        end
        else begin
            count   <= count + 20'd1;
            REFRESH <= 1'b0;
        end
    end
    
endmodule
