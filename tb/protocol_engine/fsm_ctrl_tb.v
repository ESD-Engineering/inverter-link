`timescale 1ns / 1ps

module fsm_ctrl_tb_v2;

    // Ingressi DUT
    reg rst, clk;
    reg start_cmd;
    reg silence_ok;
    reg turn_done;
    reg tx_done;
    reg rx_done;

    // Uscite DUT
    wire de;
    wire nre;
    wire tx_start;
    wire rx_start;
    wire turn_timer_en;
    wire busy;

    integer error_count = 0;

    // Codifica degli stati
    localparam CTRL_IDLE      = 3'b000,
               CTRL_TURN_TX   = 3'b001,
               CTRL_START_TX  = 3'b010,
               CTRL_TX_ACTIVE = 3'b011,
               CTRL_TURN_RX   = 3'b100,
               CTRL_START_RX  = 3'b101,
               CTRL_RX_ACTIVE = 3'b110;

    // Istanza DUT
    fsm_ctrl DUT (.clk(clk), .rst(rst),
        
        .start_cmd(start_cmd),
        .silence_ok(silence_ok),
        .turn_done(turn_done),
        .tx_done(tx_done),
        .rx_done(rx_done),
        
        .de(de),
        .nre(nre),
        .tx_start(tx_start),
        .rx_start(rx_start),
        .turn_timer_en(turn_timer_en),
        .busy(busy)
    );

    // Generazione clock: periodo 10 ns (100 MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;

    // Monitor
    initial begin
        $monitor("T=%0t | rst=%b | state=%b | next=%b | IN: cmd=%b sil=%b t_done=%b tx_d=%b rx_d=%b | OUT: de=%b nre=%b tx_s=%b rx_s=%b t_en=%b busy=%b",
                 $time, rst, DUT.state, DUT.nxt_state,
                 start_cmd, silence_ok, turn_done, tx_done, rx_done,
                 de, nre, tx_start, rx_start, turn_timer_en, busy);
    end

    initial begin
        // Inizializzazione
        rst = 1'b1;
        start_cmd = 1'b0;
        silence_ok = 1'b0;
        turn_done = 1'b0;
        tx_done = 1'b0;
        rx_done = 1'b0;

        // TEST 1: RESET INIZIALE
        repeat(3) @(negedge clk);
        rst = 1'b0;

        // Dovremo essere in IDLE con uscite corrette
        #1;
        if (DUT.state != CTRL_IDLE || {de, nre, busy} != 3'b010)
            error_count = error_count + 1;

        // TEST 2: BLOCCO AVVIO SENZA SILENZIO (silence_ok = 0)
        @(negedge clk);
        start_cmd = 1'b1;
        silence_ok = 1'b0;
        
        // Non deve cambiare stato
        repeat(3) @(negedge clk);
        #1;
        if (DUT.state != CTRL_IDLE)
            error_count = error_count + 1;

        // Arriva silenzio -> deve avviare CTRL_TURN_TX
        silence_ok = 1'b1;
        @(negedge clk);
        start_cmd = 1'b0;
        silence_ok = 1'b0;

        #1;
        if (DUT.state != CTRL_TURN_TX || {de, nre, turn_timer_en, busy} != 4'b1111)
            error_count = error_count + 1;

        // Turnaround TX completato -> CTRL_START_TX (1 ciclo) -> CTRL_TX_ACTIVE
        repeat(2) @(negedge clk);
        turn_done = 1'b1;
        @(negedge clk);
        turn_done = 1'b0;

        #1;
        if (DUT.state != CTRL_START_TX || tx_start != 1)
            error_count = error_count + 1;

        @(negedge clk);
        #1;
        if (DUT.state != CTRL_TX_ACTIVE || tx_start !== 0)
            error_count = error_count + 1;

        // Fine trasmissione -> CTRL_TURN_RX
        repeat(3) @(negedge clk);
        tx_done = 1'b1;
        @(negedge clk);
        tx_done = 1'b0;

        #1;
        if (DUT.state != CTRL_TURN_RX || {de, nre, turn_timer_en, busy} != 4'b0011)
            error_count = error_count + 1;

        // Turnaround RX completato -> CTRL_START_RX (1 ciclo) -> CTRL_RX_ACTIVE
        repeat(2) @(negedge clk);
        turn_done = 1'b1;
        @(negedge clk);
        turn_done = 1'b0;

        #1;
        if (DUT.state != CTRL_START_RX || rx_start != 1)
            error_count = error_count + 1;

        @(negedge clk);
        #1;
        if (DUT.state != CTRL_RX_ACTIVE || rx_start != 0)
            error_count = error_count + 1;

        // Fine ricezione -> rientro in CTRL_IDLE
        repeat(3) @(negedge clk);
        rx_done = 1'b1;
        @(negedge clk);
        rx_done = 1'b0;

        #1;
        if (DUT.state != CTRL_IDLE || {de, nre, busy} != 3'b010)
            error_count = error_count + 1;

        // TEST 3: TRANSAZIONE NOMINALE DIRETTA
        repeat(2) @(negedge clk);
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

        // Attesa TX
        repeat(4) @(negedge clk);
        tx_done = 1'b1;
        @(negedge clk);
        tx_done = 1'b0;

        // Turnaround RX
        repeat(2) @(negedge clk);
        turn_done = 1'b1;
        @(negedge clk);
        turn_done = 1'b0;

        // Attesa RX
        repeat(4) @(negedge clk);
        rx_done = 1'b1;
        @(negedge clk);
        rx_done = 1'b0;

        #1;
        if (DUT.state != CTRL_IDLE)
            error_count = error_count + 1;

        // TEST 4: RESET ASINCRONO DURANTE TX_ACTIVE
        repeat(2) @(negedge clk);
        start_cmd = 1'b1;
        silence_ok = 1'b1;
        @(negedge clk);
        start_cmd = 1'b0;
        silence_ok = 1'b0;

        repeat(2) @(negedge clk);
        turn_done = 1'b1;
        @(negedge clk);
        turn_done = 1'b0;

        repeat(2) @(negedge clk);
        #2 rst = 1'b1; // Reset asincrono

        #1;
        if (DUT.state != CTRL_IDLE || {de, nre, busy} != 3'b010)
            error_count = error_count + 1;

        repeat(2) @(negedge clk);
        rst = 1'b0;

        // RISULTATO FINALE
        repeat(2) @(negedge clk);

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