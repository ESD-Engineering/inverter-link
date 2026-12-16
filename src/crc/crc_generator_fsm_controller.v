`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: 
// 
// Create Date: 13.12.2026 07:57:05
// Design Name: 
// Module Name: crc_generator_fsm_controller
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

// Macchina a stati del crc_generator. 
module crc_generator_fsm_controller(
    input wire clk, rst, start, hit_8, hit_len, 
    output reg en_len, en_xor, en_shift, finish, en_save_crc, en_save_data, clear, en_8
    );
    
    // Definiamo dei parametri per gli stati. 
    parameter IDLE=2'b00, XOR_LOGIC=2'b01, CHECK_AND_SHIFT=2'b10, FINISHED=2'b11; 
    
    // Definiamo dei reg interni per state e state_next
    reg[1:0] state, state_next; 
    
    // Memorizzazione dello stato.
    always @(posedge clk, posedge rst)
        if(rst==1'b1) state <= IDLE; 
        else state <= state_next; 
        
    // Stato successivo. 
    always @(state, start, hit_8, hit_len)
        case(state)
            IDLE: if(start==1'b1) state_next = XOR_LOGIC; 
                  else state_next = IDLE; 
            XOR_LOGIC : state_next = CHECK_AND_SHIFT;  
            CHECK_AND_SHIFT: if(hit_8==1'b1 && hit_len==1'b0) state_next=XOR_LOGIC; 
                             else if(hit_len==1'b1 && hit_8==1'b1) state_next = FINISHED; 
                             else state_next = CHECK_AND_SHIFT; 
            FINISHED: state_next = IDLE;
            default: state_next = IDLE;  
        endcase
    
    // Uscite. 
    always @(state, start, hit_8, hit_len)
        case(state)
            IDLE: begin en_len=1'b0; en_xor=1'b0; en_shift=1'b0; finish=1'b0; en_save_crc=1'b0; en_8=1'b0; 
                  if(start==1'b1) begin en_save_data=1'b1; clear=1'b0; end 
                  else begin en_save_data = 1'b0; clear=1'b1; end 
                  end
            XOR_LOGIC: begin en_len=1'b1; en_xor=1'b1; en_shift=1'b0; 
                             finish = 1'b0; en_save_crc=1'b1; clear=1'b0; 
                             en_8=1'b0; en_save_data=1'b0; 
                       end
            CHECK_AND_SHIFT: begin en_len=1'b0; en_xor=1'b0; en_shift=1'b1; finish=1'b0; en_save_crc=1'b1; clear=1'b0; en_8=1'b1;  
                             if(hit_8==1'b0 && hit_len==1'b0) en_save_data=1'b1; 
                             else en_save_data=1'b0; 
                             end 
            FINISHED: begin en_len=1'b0; en_xor=1'b0; en_shift=1'b0;  
                            finish=1'b1; en_save_crc=1'b0; clear=1'b0; 
                            en_save_data=1'b0; en_8=1'b0; 
                      end
            default: begin en_len=1'b0; en_xor=1'b0; en_shift=1'b0;  
                            finish=1'b0; en_save_crc=1'b0; clear=1'b1; 
                            en_save_data=1'b0; en_8=1'b0; 
                      end
            endcase
            
    
endmodule
