`timescale 1ns / 1ps
//////////////////////////////////////////////////////////////////////////////////
// Company: 
// Engineer: Mattia Cherchi
// 
// Create Date: 12.12.2026 20:15:03
// Design Name: 
// Module Name: crc_generator_datapath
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


module crc_generator_datapath(
    input wire [7:0] data_in, // byte del dato in ingresso al registro. 
    input wire [15:0] crc_data, // crc che viene dalla risposta dell'inverter.
    input wire [1:0] sel_protocol, // segnale che viene da un controllo in risposta a un accesso in memoria, probabilmente id di un protocollo (dobbiamo trovare una codifica adeguata)
    input wire reg_count_is_2, // segnale che viene da qualche memoria, (tabella dei dispositiv) è legato al modbus e a quanti registri occupa la grandezza.  
    input wire clk, rst, en_save_crc, en_save_data, clear, en_shift, en_xor, finish, en_8, en_len, 
    output wire hit8, hit_len, crc_ok, 
    output wire [15:0] crc_out // crc in uscita che viene generato se ci serve
    );
    
    // Istanziamo prima di tutto i registri.
    wire [15:0] crc_reg, crc_out_reg;
    wire [7:0] data_out_8;   
    registro_parametrico_enable #(.n_bit(16)) crc_register (.clk(clk), .rst(rst), .E(en_save_crc), 
                                                            .clear(clear), .D(crc_reg), .Q(crc_out_reg));
    registro_parametrico_enable #(.n_bit(8)) data_register (.clk(clk), .rst(rst), .E(en_save_data), 
                                                             .clear(clear), .D(data_in), .Q(data_out_8));
                                                             
    // L'uscita crc_out_reg entra dentro un mux 2x1 che viene abilitato dal segnale en_xor. 
    wire [15:0] xor_in;
    wire [15:0] data_out_16;  
    mux_parametrico #(.n_bit(16)) mux (.in1(data_out_16), .in2(16'd0), .sel(en_xor), .outIn(xor_in));
    
    // Invece l'uscita del registro entra dentro il blocco di concatenazione. 
    concat_data DUT_CONCAT(.data_in(data_out_8), .data_out(data_out_16));
    
    // Adesso dobbiamo fare l'xor tra data_out e xor_in
    wire [15:0] xor_result;
    assign xor_result = crc_out_reg ^ xor_in; 
    
    // Il polinomio lo selezioniamo da sel_protocol. 
    wire [15:0] poly; 
    mux_parametrico #(.n_bit(16)) DUT_SEL_POLY (.in1(16'h8408), .in2(16'ha001), .sel(sel_protocol[1]), .outIn(poly)); 
    
    // Questo segnale entra dentro il blocco check_and_shift 
    wire valid, invert_out;
    assign invert_out = sel_protocol[1] == 1'b1 ? 1'b1 : 1'b0;  
    check_and_shift DUT_CHECK_AND_SHIFT (.crc_in(xor_result), .poly(poly), .en_shift(en_shift), .finish(finish), .invert_out(invert_out), .valid(valid), .crc_out(crc_out), .crc_reg(crc_reg));
    
    // Assegnamo il segnale crc_ok. 
    assign crc_ok = (valid == 1'b1 && crc_out == crc_data) ? 1'b1 : 1'b0; 
    
    // Istanziamo anche i contatori che servono effettivamente solo per la temporizzazione della macchina a stati. 
    counter_max #(.count_max(8)) count_8 (.clk(clk), .rst(rst), .en(en_8), .hit(hit8));
    counter_hit_len count_len (.clk(clk), .rst(rst), .en(en_len), .clear(clear), .sel_protocol(sel_protocol), .reg_count_is_2(reg_count_is_2),  .hit(hit_len));     
      
endmodule
