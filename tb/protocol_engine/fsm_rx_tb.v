`timescale 1ns / 1ps

module fsm_rx_tb_v2;

    // Ingressi DUT
    reg rst, clk;
    reg rx_start;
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

    // Uscite DUT
    wire buf_wr;
    wire check_start;
    wire buf_flush;
    wire payload_rd;
    wire mem_wr;
    wire rx_ok;
    wire error;
    wire rx_done;

    integer error_count = 0;

    // Codifica stati
    localparam [2:0] RX_IDLE       = 3'b000,
                     RX_WAIT_START = 3'b001,
                     RX_RECEIVE    = 3'b010,
                     RX_CHECK      = 3'b011,
                     RX_ERROR      = 3'b100,
                     RX_SUCCESS    = 3'b101;

    // Istanza DUT
    fsm_rx DUT (.clk(clk), .rst(rst),
        .rx_start(rx_start),
        .rx_byte_valid(rx_byte_valid),
        .start_valid(start_valid),
        .resp_timeout(resp_timeout),
        .buf_full(buf_full),
        .byte_timeout(byte_timeout),
        .frame_end(frame_end),
        .integrity_ok(integrity_ok),
        .integrity_err(integrity_err),
        .flush_done(flush_done),
        .payload_done(payload_done),
        
        .buf_wr(buf_wr),
        .check_start(check_start),
        .buf_flush(buf_flush),
        .payload_rd(payload_rd),
        .mem_wr(mem_wr),
        .rx_ok(rx_ok),
        .error(error),
        .rx_done(rx_done)
    );

    // Clock: periodo 10 ns (100 MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Monitor
    initial begin
        $monitor("T=%0t | rst=%b | STATE=%b | NEXT=%b | IN: start=%b rdy=%b sval=%b rto=%b full=%b bto=%b end=%b ok=%b err=%b fld=%b pld=%b | OUT: wr=%b chk=%b fl=%b rd=%b mwr=%b ok=%b err=%b done=%b",
                 $time, rst, DUT.state, DUT.nxt_state,
                 rx_start, rx_byte_valid, start_valid,
                 resp_timeout, buf_full, byte_timeout,
                 frame_end, integrity_ok, integrity_err,
                 flush_done, payload_done,
                 buf_wr, check_start, buf_flush,
                 payload_rd, mem_wr, rx_ok, error, rx_done);
    end

    task check_state_and_moore;
        input [255:0] name;
        input [2:0] exp_state;      // Valori attesi
        input [6:0] exp_moore;      // {check_start, buf_flush, payload_rd, mem_wr, rx_ok, error, rx_done}
        reg [6:0] actual_moore;
        begin
            #1;
            actual_moore = {check_start, buf_flush, payload_rd, mem_wr, rx_ok, error, rx_done};
            if (DUT.state != exp_state || actual_moore != exp_moore) begin
                $display("[ERRORE @ %0t | %0s] Atteso stato=%b moore=%b | Trovato stato=%b moore=%b",
                       $time, name, exp_state, exp_moore, DUT.state, actual_moore);
                error_count = error_count + 1;
            end
        end
    endtask

    initial begin
        // Inizializzazione
        rst = 1'b1;
        rx_start = 1'b0;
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

        // TEST 1: RESET
        repeat (3) @(negedge clk);
        rst = 1'b0;
        check_state_and_moore("TEST 1 RESET", RX_IDLE, 7'b0_00_00_00);

        // TEST 2: RICEZIONE CORRETTA
        @(negedge clk); 
        rx_start = 1'b1;
        @(negedge clk); 
        rx_start = 1'b0;    // Impulso
        check_state_and_moore("TEST 2 WAIT_START", RX_WAIT_START, 7'b0_00_00_00);

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        start_valid = 1'b1;
        #1;
        if (buf_wr != 1'b1) begin
            $display("[ERRORE @ %0t | TEST 2] Atteso buf_wr=1 sul primo byte valido", $time);
            error_count = error_count + 1;
        end
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        start_valid = 1'b0;

        // 3 byte di payload
        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1;
        #1;
        if (buf_wr != 1'b1) begin
            $display("[ERRORE @ %0t | TEST 2] Atteso buf_wr=1 su byte 1", $time);
            error_count = error_count + 1;
        end
        @(negedge clk); 
        rx_byte_valid = 1'b0;

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1;
        #1;
        if (buf_wr !== 1'b1) begin
            $display("[ERRORE @ %0t | TEST 2] Atteso buf_wr=1 su byte 2", $time);
            error_count = error_count + 1;
        end
        @(negedge clk); 
        rx_byte_valid = 1'b0;

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        frame_end = 1'b1;
        #1;
        if (buf_wr != 1'b1) begin
            $display("[ERRORE @ %0t | TEST 2] Atteso buf_wr=1 su ultimo byte", $time);
            error_count = error_count + 1;
        end
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        frame_end = 1'b0;

        check_state_and_moore("TEST 2 RX_CHECK", RX_CHECK, 7'b1_00_00_00);

        repeat (2) @(negedge clk);
        integrity_ok = 1'b1;
        @(negedge clk);
        integrity_ok = 1'b0;

        check_state_and_moore("TEST 2 RX_SUCCESS", RX_SUCCESS, 7'b0_01_11_01);

        repeat (3) @(negedge clk);
        payload_done = 1'b1;
        @(negedge clk);
        payload_done = 1'b0;
        check_state_and_moore("TEST 2 RITORNO IDLE", RX_IDLE, 7'b0_00_00_00);

        // TEST 3: CRC ERRATO
        @(negedge clk); 
        rx_start = 1'b1;
        @(negedge clk); 
        rx_start = 1'b0;

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        start_valid = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        start_valid = 1'b0;

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        frame_end = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        frame_end = 1'b0;
        check_state_and_moore("TEST 3 RX_CHECK", RX_CHECK, 7'b1_00_00_00);

        repeat (2) @(negedge clk);
        integrity_err = 1'b1;
        @(negedge clk);
        integrity_err = 1'b0;

        check_state_and_moore("TEST 3 RX_ERROR", RX_ERROR, 7'b0_10_00_11);

        repeat (2) @(negedge clk);
        flush_done = 1'b1;
        @(negedge clk);
        flush_done = 1'b0;
        check_state_and_moore("TEST 3 RITORNO IDLE", RX_IDLE, 7'b0_00_00_00);

        // TEST 4: TIMEOUT RISPOSTA
        @(negedge clk); 
        rx_start = 1'b1;
        @(negedge clk); 
        rx_start = 1'b0;

        repeat (2) @(negedge clk);
        resp_timeout = 1'b1;
        @(negedge clk);
        resp_timeout = 1'b0;

        check_state_and_moore("TEST 4 RX_ERROR", RX_ERROR, 7'b0_10_00_11);

        repeat (2) @(negedge clk);
        flush_done = 1'b1;
        @(negedge clk);
        flush_done = 1'b0;
        check_state_and_moore("TEST 4 RITORNO IDLE", RX_IDLE, 7'b0_00_00_00);

        // TEST 5: PRIMO BYTE NON VALIDO
        @(negedge clk); 
        rx_start = 1'b1;
        @(negedge clk); 
        rx_start = 1'b0;

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        start_valid = 1'b0;
        #1;
        if (buf_wr != 1'b0) begin
            $display("[ERRORE @ %0t | TEST 5] Atteso buf_wr=0 su start_valid=0", $time);
            error_count = error_count + 1;
        end
        @(negedge clk);
        rx_byte_valid = 1'b0;

        check_state_and_moore("TEST 5 RX_ERROR", RX_ERROR, 7'b0_10_00_11);

        repeat (2) @(negedge clk);
        flush_done = 1'b1;
        @(negedge clk);
        flush_done = 1'b0;
        check_state_and_moore("TEST 5 RITORNO IDLE", RX_IDLE, 7'b0_00_00_00);

        // TEST 6: TIMEOUT INTER-BYTE
        @(negedge clk); 
        rx_start = 1'b1;
        @(negedge clk); 
        rx_start = 1'b0;

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        start_valid = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        start_valid = 1'b0;

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0;

        byte_timeout = 1'b1;
        @(negedge clk);
        byte_timeout = 1'b0;

        check_state_and_moore("TEST 6 RX_ERROR", RX_ERROR, 7'b0_10_00_11);

        repeat (2) @(negedge clk);
        flush_done = 1'b1;
        @(negedge clk);
        flush_done = 1'b0;
        check_state_and_moore("TEST 6 RITORNO IDLE", RX_IDLE, 7'b0_00_00_00);

        // TEST 7: BUFFER PIENO
        @(negedge clk); 
        rx_start = 1'b1;
        @(negedge clk); 
        rx_start = 1'b0;

        repeat (2) @(negedge clk);
        rx_byte_valid = 1'b1; 
        start_valid = 1'b1;
        @(negedge clk);
        rx_byte_valid = 1'b0; 
        start_valid = 1'b0;

        repeat (2) @(negedge clk);
        buf_full = 1'b1;
        #1;
        if (buf_wr != 1'b0) begin
            $display("[ERRORE @ %0t | TEST 7] Atteso buf_wr=0 con buf_full=1", $time);
            error_count = error_count + 1;
        end
        @(negedge clk);
        buf_full = 1'b0;

        check_state_and_moore("TEST 7 RX_ERROR", RX_ERROR, 7'b0_10_00_11);

        repeat (2) @(negedge clk);
        flush_done = 1'b1;
        @(negedge clk);
        flush_done = 1'b0;
        check_state_and_moore("TEST 7 RITORNO IDLE", RX_IDLE, 7'b0_00_00_00);

        // RISULTATO FINALE
        repeat (2) @(negedge clk);
        $display("--------------------------------");
        $display("Errori rilevati: %0d", error_count);
        if (error_count == 0)
            $display("TUTTI I TEST SUPERATI");
        else
            $display("TEST FALLITI");
        $display("--------------------------------");
        
        $finish;
    end

endmodule