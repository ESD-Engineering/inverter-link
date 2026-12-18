`timescale 1ns / 1ps

module crc_generator_top_tb;

    reg clk, rst, start, reg_count_is_2; 
    reg [7:0] data_in; 
    reg [15:0] crc_data; 
    reg [1:0] sel_protocol; 

    wire crc_ok, finish, one_byte_done; 
    wire [15:0] crc_out; 

    crc_generator_top DUT_CRC_GENERATOR (
        .clk            (clk), 
        .rst            (rst), 
        .start          (start),
        .finish         (finish),
        .one_byte_done  (one_byte_done), 
        .data_in        (data_in),  
        .sel_protocol   (sel_protocol), 
        .reg_count_is_2 (reg_count_is_2),  
        .crc_out        (crc_out)
    );

    always #5 clk = !clk; 

    reg [7:0] modbus_tx_pkt [0:5];
    reg [7:0] modbus_rx_pkt [0:6];
    reg [7:0] aurora_tx_pkt [0:7];
    reg [7:0] aurora_rx_pkt [0:5];
    integer i;

    initial begin
        // 1. Modbus TX (6 byte) -> CRC atteso = 16'hC40B
        modbus_tx_pkt[0] = 8'h01;
        modbus_tx_pkt[1] = 8'h03;
        modbus_tx_pkt[2] = 8'h00;
        modbus_tx_pkt[3] = 8'h01;
        modbus_tx_pkt[4] = 8'h00;
        modbus_tx_pkt[5] = 8'h01;

        // 2. Modbus RX 32-bit (7 byte) -> CRC atteso = 16'h78B2
        modbus_rx_pkt[0] = 8'h31;
        modbus_rx_pkt[1] = 8'h32;
        modbus_rx_pkt[2] = 8'h33;
        modbus_rx_pkt[3] = 8'h34;
        modbus_rx_pkt[4] = 8'h35;
        modbus_rx_pkt[5] = 8'h36;
        modbus_rx_pkt[6] = 8'h37;

        // 3. Aurora TX (8 byte) -> CRC atteso = 16'hB592
        aurora_tx_pkt[0] = 8'h02;
        aurora_tx_pkt[1] = 8'h03;
        aurora_tx_pkt[2] = 8'h00;
        aurora_tx_pkt[3] = 8'h00;
        aurora_tx_pkt[4] = 8'h00;
        aurora_tx_pkt[5] = 8'h00;
        aurora_tx_pkt[6] = 8'h00;
        aurora_tx_pkt[7] = 8'h00;

        // 4. Aurora RX (6 byte) -> CRC atteso = 16'h023D
        aurora_rx_pkt[0] = 8'h00;
        aurora_rx_pkt[1] = 8'h06;
        aurora_rx_pkt[2] = 8'h44;
        aurora_rx_pkt[3] = 8'h96;
        aurora_rx_pkt[4] = 8'h00;
        aurora_rx_pkt[5] = 8'h00;

        // Reset iniziale
        clk            = 1'b0; 
        rst            = 1'b1; 
        start          = 1'b0; 
        reg_count_is_2 = 1'b0;
        sel_protocol   = 2'b00;
        data_in        = 8'h00;
        crc_data       = 16'h0000;

        #20 @(negedge clk) rst = 1'b0; 
        @(negedge clk);
        
        // =================================================================
        // TEST 1: Modbus TX (6 byte)
        // =================================================================
        sel_protocol   = 2'b00;
        reg_count_is_2 = 1'b0;
        crc_data       = 16'hcad5;
        data_in        = modbus_tx_pkt[0];
        start          = 1'b1;
        @(negedge clk);
        start          = 1'b0;

        for (i = 1; i < 6; i = i + 1) begin
            // Aspetta finché la FSM non chiede il byte successivo
            @(posedge DUT_CRC_GENERATOR.en_save_data);
            @(negedge clk);
            data_in = modbus_tx_pkt[i];
        end

        // Aspetta che la FSM arrivi in FINISHED
        wait (DUT_CRC_GENERATOR.finish == 1'b1);
        #2;
        $display("[TEST 1 - Modbus TX] crc_out = 0x%04X (Atteso: 0xC40B) | crc_ok = %b", crc_out, crc_ok);
        @(negedge clk);
        #20;
        
        

        // =================================================================
        // TEST 2: Modbus RX 32-bit (7 byte)
        // =================================================================
        sel_protocol   = 2'b01;
        reg_count_is_2 = 1'b1;
        crc_data       = 16'hB278;
        data_in        = modbus_rx_pkt[0];
        start          = 1'b1;
        @(negedge clk);
        start          = 1'b0;

        for (i = 1; i < 7; i = i + 1) begin
            wait (DUT_CRC_GENERATOR.en_save_data == 1'b1);
            data_in = modbus_rx_pkt[i];
            @(negedge clk);
        end

        wait (DUT_CRC_GENERATOR.finish == 1'b1);
        #2;
        $display("[TEST 2 - Modbus RX] crc_out = 0x%04X (Atteso: 0x78B2) | crc_ok = %b", crc_out, crc_ok);
        @(negedge clk);
        #20;

        // =================================================================
        // TEST 3: Aurora TX (8 byte)
        // =================================================================
        sel_protocol   = 2'b10;
        reg_count_is_2 = 1'b0;
        crc_data       = 16'hB701;
        data_in        = aurora_tx_pkt[0];
        start          = 1'b1;
        @(negedge clk);
        start          = 1'b0;

        for (i = 1; i < 8; i = i + 1) begin
            wait (DUT_CRC_GENERATOR.en_save_data == 1'b1);
            data_in = aurora_tx_pkt[i];
            @(negedge clk);
        end

        wait (DUT_CRC_GENERATOR.finish == 1'b1);
        #2;
        $display("[TEST 3 - Aurora TX] crc_out = 0x%04X (Atteso: 0xB592) | crc_ok = %b", crc_out, crc_ok);
        @(negedge clk);
        #20;

        // =================================================================
        // TEST 4: Aurora RX con CRC ERRATO (Atteso crc_ok = 0)
        // =================================================================
        sel_protocol   = 2'b11;
        crc_data       = 16'hFFFF; 
        data_in        = aurora_rx_pkt[0];
        start          = 1'b1;
        @(negedge clk);
        start          = 1'b0;

        for (i = 1; i < 6; i = i + 1) begin
            wait (DUT_CRC_GENERATOR.en_save_data == 1'b1);
            data_in = aurora_rx_pkt[i];
            @(negedge clk);
        end

        wait (DUT_CRC_GENERATOR.finish == 1'b1);
        #2;
        $display("[TEST 4 - Aurora RX Errato] crc_out = 0x%04X (Atteso: 0x023D) | crc_ok = %b", crc_out, crc_ok);
        @(negedge clk);
        #20;

        $finish;
    end 

endmodule