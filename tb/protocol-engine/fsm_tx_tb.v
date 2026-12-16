
`timescale 1ns / 1ps

module fsm_tx_tb_v2;

    // Segnali verso il DUT
    reg rst, clk;
    reg tx_start;
    reg byte_ready;
    reg uart_tx_done;
    reg frame_builded;

    // Segnali dal DUT
    wire req;
    wire start;
    wire tx_done;

    integer error_count = 0;

    // Codifica degli stati
    localparam TX_IDLE         = 3'b000,
               TX_PREPARE_BYTE = 3'b001,
               TX_SEND_BYTE    = 3'b010,
               TX_WAIT_TX_DONE = 3'b011,
               TX_NEXT_BYTE    = 3'b100,
               TX_COMPLETE     = 3'b101;

    // Istanza DUT
    fsm_tx DUT (
        .rst(rst),
        .clk(clk),
        .tx_start(tx_start),
        .byte_ready(byte_ready),
        .uart_tx_done(uart_tx_done),
        .frame_builded(frame_builded),
        .req(req),
        .start(start),
        .tx_done(tx_done)
    );

    // Generazione clock: periodo 10 ns (la Basys3 ha freq. 100MHz)
    initial clk = 0;
    always #5 clk = ~clk;

    // Monitor
    initial begin
        $monitor("T=%0t | rst=%b | state=%b | next=%b | IN: tx_start=%b byte_ready=%b uart_done=%b frame_builded=%b | OUT: req=%b start=%b tx_done=%b",
                 $time, rst, DUT.state, DUT.nxt_state,
                 tx_start, byte_ready, uart_tx_done, frame_builded,
                 req, start, tx_done);
    end

    initial begin

        // Inizializzazione
        rst = 1;
        tx_start = 0;
        byte_ready = 0;
        uart_tx_done = 0;
        frame_builded = 0;

        // TEST 1: RESET INIZIALE
        repeat(3) @(posedge clk);
        #1 rst = 0;

        // Lo stato deve essere IDLE
        #1;
        if (DUT.state !== TX_IDLE)
            error_count = error_count + 1;

        // TEST 2: FRAME DA 1 BYTE
        #10 tx_start = 1;
        @(posedge clk);
        #1 tx_start = 0;

        // Attesa byte
        repeat(2) @(posedge clk);
        #1 byte_ready = 1;
        frame_builded = 1;

        // Invio byte
        @(posedge clk);
        #1 byte_ready = 0;

        @(posedge clk);

        // UART termina la trasmissione
        repeat(5) @(posedge clk);
        #1 uart_tx_done = 1;

        @(posedge clk);
        #1 uart_tx_done = 0;

        @(posedge clk);
        #1 frame_builded = 0;

        // Verifica completamento
        #1;
        if (DUT.state !== TX_COMPLETE || tx_done !== 1)
            error_count = error_count + 1;

        @(posedge clk);
        #1;

        // TEST 3: FRAME DA 3 BYTE
        #10 tx_start = 1;
        @(posedge clk);
        #1 tx_start = 0;

        // BYTE 1
        repeat(2) @(posedge clk);
        #1 byte_ready = 1;

        @(posedge clk);
        #1 byte_ready = 0;

        @(posedge clk);

        // Byte inviato dalla UART
        repeat(5) @(posedge clk);
        #1 uart_tx_done = 1;

        @(posedge clk);
        #1 uart_tx_done = 0;

        @(posedge clk);
        #1;

        // BYTE 2
        repeat(2) @(posedge clk);
        #1 byte_ready = 1;

        @(posedge clk);
        #1 byte_ready = 0;

        @(posedge clk);

        repeat(5) @(posedge clk);
        #1 uart_tx_done = 1;

        @(posedge clk);
        #1 uart_tx_done = 0;

        @(posedge clk);
        #1;

        // BYTE 3 (ULTIMO)
        repeat(2) @(posedge clk);
        #1 byte_ready = 1;
        frame_builded = 1;

        @(posedge clk);
        #1 byte_ready = 0;

        @(posedge clk);

        repeat(5) @(posedge clk);
        #1 uart_tx_done = 1;

        @(posedge clk);
        #1 uart_tx_done = 0;

        @(posedge clk);
        #1 frame_builded = 0;

        // Verifica completamento
        #1;
        if (DUT.state !== TX_COMPLETE || tx_done !== 1)
            error_count = error_count + 1;

        @(posedge clk);
        #1;

        // TEST 4: RESET DURANTE TX
        tx_start = 1;
        @(posedge clk);
        #1 tx_start = 0;

        repeat(2) @(posedge clk);
        #1 byte_ready = 1;

        @(posedge clk);
        #1 byte_ready = 0;

        @(posedge clk);

        // Reset asincrono durante TX_WAIT_TX_DONE
        #2 rst = 1;

        #1;
        if (DUT.state !== TX_IDLE)
            error_count = error_count + 1;

        #10 rst = 0;

        // RISULTATO FINALE
        #20;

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
