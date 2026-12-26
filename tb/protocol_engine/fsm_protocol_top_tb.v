`timescale 1ns / 1ps

module fsm_protocol_top_tb_v2;

    // Clock e Reset
    reg rst, clk;

    // Ingressi verso fsm_ctrl
    reg start_cmd;
    reg silence_ok;
    reg turn_done;

    // Ingressi verso fsm_tx
    reg byte_ready;
    reg uart_tx_done;
    reg frame_built;

    // Ingressi verso fsm_rx
    reg rx_byte_valid;
    reg start_valid;
    reg resp_timeout;
    reg buf_full;
    reg byte_timeout;
    reg frame_end;
    reg integrity_ok;
    reg integrity_err;
    reg flush_done;
    reg payload_done;

    // Uscite complessive del Top
    wire de, nre, turn_timer_en, busy;
    wire req, uart_tx_start;
    wire buf_wr, check_start, buf_flush, payload_rd, mem_wr, rx_ok, error;

    integer error_count = 0;

    // Codifica stati per verifiche automatiche
    localparam CTRL_IDLE = 3'b000,
               TX_IDLE   = 3'b000,
               RX_IDLE   = 3'b000;

    // Istanza del modulo Top
    fsm_protocol_top DUT (
        .clk(clk), .rst(rst),
        
        .start_cmd(start_cmd), .silence_ok(silence_ok), .turn_done(turn_done),
        .de(de), .nre(nre), .turn_timer_en(turn_timer_en), .busy(busy),
        
        .byte_ready(byte_ready), .uart_tx_done(uart_tx_done), .frame_built(frame_built),
        .req(req), .uart_tx_start(uart_tx_start),
        
        .rx_byte_valid(rx_byte_valid), .start_valid(start_valid), .resp_timeout(resp_timeout),
        .buf_full(buf_full), .byte_timeout(byte_timeout), .frame_end(frame_end),
        .integrity_ok(integrity_ok), .integrity_err(integrity_err),
        .flush_done(flush_done), .payload_done(payload_done),
        
        .buf_wr(buf_wr), .check_start(check_start), .buf_flush(buf_flush),
        .payload_rd(payload_rd), .mem_wr(mem_wr), .rx_ok(rx_ok), .error(error)
    );

    // Clock: periodo 10 ns (100 MHz)
    initial clk = 0;
    always #5 clk = ~clk;

    // Monitor
    initial begin
        $monitor("T=%0t | rst=%b | CTRL=%b TX=%b RX=%b | DE=%b nRE=%b busy=%b | req=%b u_st=%b | b_wr=%b chk=%b b_fl=%b m_wr=%b ok=%b err=%b",
                 $time, rst, DUT.u_fsm_ctrl.state, DUT.u_fsm_tx.state, DUT.u_fsm_rx.state,
                 de, nre, busy, req, uart_tx_start, buf_wr, check_start, buf_flush, mem_wr, rx_ok, error);
    end

    initial begin
        // Inizializzazione
        rst = 1'b1;
        
        start_cmd = 1'b0; 
        silence_ok = 1'b0; 
        turn_done = 1'b0;
        
        byte_ready = 1'b0; 
        uart_tx_done = 1'b0; 
        frame_built = 1'b0;
        
        rx_byte_valid = 1'b0; 
        start_valid = 1'b0; 
        resp_timeout = 1'b0;
        buf_full = 1'b0; 
        byte_timeout = 1'b0; 
        frame_end = 1'b0;
        integrity_ok = 1'b0; 
        integrity_err = 1'b0; 
        flush_done = 1'b0; 
        payload_done = 1'b0;

        // TEST 1: RESET INIZIALE
        repeat(3) @(negedge clk);
        rst = 1'b0;

        #1;
        if (DUT.u_fsm_ctrl.state != CTRL_IDLE || DUT.u_fsm_tx.state != TX_IDLE || DUT.u_fsm_rx.state != RX_IDLE)
            error_count = error_count + 1;

        // TEST 2: TRANSAZIONE (TX 2 byte -> RX 3 byte con CRC OK)
        @(negedge clk);
        start_cmd = 1'b1; 
        silence_ok = 1'b1;
        @(negedge clk);
        start_cmd = 1'b0; 
        silence_ok = 1'b0;

        // Turnaround TX
        repeat(2) @(negedge clk);
        turn_done = 1'b1;
        @(negedge clk);
        turn_done = 1'b0;

        // FASE TX: BYTE 1
        repeat(2) @(negedge clk);
        byte_ready = 1'b1;
        @(negedge clk);
        byte_ready = 1'b0;

        repeat(4) @(negedge clk);
        uart_tx_done = 1'b1;
        @(negedge clk);
        uart_tx_done = 1'b0;

        // FASE TX: BYTE 2 (ULTIMO)
        repeat(2) @(negedge clk);
        byte_ready = 1'b1;
        frame_built = 1'b1;
        @(negedge clk);
        byte_ready = 1'b0;

        repeat(4) @(negedge clk);
        uart_tx_done = 1'b1;
        @(negedge clk);
        uart_tx_done = 1'b0;

        @(negedge clk);
        frame_built = 1'b0;

        // TURNAROUND RX 
        repeat(3) @(negedge clk);
        turn_done = 1'b1;
        @(negedge clk);
        turn_done = 1'b0;

        // FASE RX: 3 BYTE + CRC VALIDO 
        repeat(2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        start_valid = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        start_valid = 1'b0;

        repeat(2) @(negedge clk);
        rx_byte_valid = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0;

        repeat(2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        frame_end = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        frame_end = 1'b0;

        // Verifica CRC corretta
        repeat(2) @(negedge clk);
        integrity_ok = 1'b1;
        @(negedge clk);
        integrity_ok = 1'b0;

        #1;
        if (mem_wr != 1'b1 || rx_ok != 1'b1)
            error_count = error_count + 1;

        // Salvataggio payload completato -> rientro in IDLE
        repeat(3) @(negedge clk);
        payload_done = 1'b1;
        @(negedge clk);
        payload_done = 1'b0;

        #1;
        if (busy != 1'b0 || DUT.u_fsm_ctrl.state != CTRL_IDLE)
            error_count = error_count + 1;

        // TEST 3: TRANSAZIONE CON ERRORE CRC (TX 1 byte -> RX 2 byte con CRC ERR)
        repeat(3) @(negedge clk);
        start_cmd = 1'b1; 
        silence_ok = 1'b1;
        @(negedge clk);
        start_cmd = 1'b0; 
        silence_ok = 1'b0;

        // Turnaround TX
        repeat(2) @(negedge clk);
        turn_done = 1'b1;
        @(negedge clk);
        turn_done = 1'b0;

        // FASE TX: 1 BYTE UNICO
        repeat(2) @(negedge clk);
        byte_ready = 1'b1; 
        frame_built = 1'b1;
        @(negedge clk);
        byte_ready = 1'b0;

        repeat(4) @(negedge clk);
        uart_tx_done = 1'b1;
        @(negedge clk);
        uart_tx_done = 1'b0;

        @(negedge clk);
        frame_built = 1'b0;

        // TURNAROUND RX
        repeat(3) @(negedge clk);
        turn_done = 1'b1;
        @(negedge clk);
        turn_done = 1'b0;

        // FASE RX: 2 BYTE + CRC ERRATO 
        repeat(2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        start_valid = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        start_valid = 1'b0;

        repeat(2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        frame_end = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        frame_end = 1'b0;

        // Verifica CRC non corretta
        repeat(2) @(negedge clk);
        integrity_err = 1'b1;
        @(negedge clk);
        integrity_err = 1'b0;

        #1;
        if (buf_flush != 1'b1 || error != 1'b1)
            error_count = error_count + 1;

        // Flush buffer completato -> rientro in IDLE
        repeat(2) @(negedge clk);
        flush_done = 1'b1;
        @(negedge clk);
        flush_done = 1'b0;

        #1;
        if (busy != 1'b0 || DUT.u_fsm_ctrl.state != CTRL_IDLE)
            error_count = error_count + 1;

        // RISULTATO FINALE
        repeat(3) @(negedge clk);

        $display("--------------------------------");
        $display("Errori rilevati: %0d", error_count);

        if (error_count == 0)
            $display("TUTTI I TEST TOP SUPERATI");
        else
            $display("TEST TOP FALLITI");

        $display("--------------------------------");

        $finish;
    end

endmodule