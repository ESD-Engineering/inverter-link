module translator_rx(
    input wire [47:0] word,
    
    output wire reg_count_is_2, 
    output wire [1:0] sel_protocol
);

    assign reg_count_is_2 = (word[43:42] == 2'b01)? 1'b1 : 1'b0;
    assign sel_protocol = (word[47:46] == 2'b01)? 2'b01 : 2'b11;   // ne prende uno dei due per forza

endmodule