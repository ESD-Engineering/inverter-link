`timescale 1ns / 1ps

module tb_mew();

    // Ingressi DUT
    reg clk, rst;
    reg [247:0] frame_in;
    reg [7:0] config_in;
    reg [6:0] address_in;
    reg payload_rd, mem_wr;

    // Uscite DUT
    wire [33:0] bram_data;
    wire [6:0] bram_address;
    wire bram_wr_en, payload_done;

    // Modello BRAM
    reg [33:0] bram [0:127];

    // Contatori
    integer errors;
    integer tests;
    integer writes;

    // Posizione del dato
    localparam MODBUS_AURORA_DATA = 2'b00;
    localparam SUNNYNET_DATA = 2'b01;
    localparam AURORA_GLOBAL_STATE = 2'b10;

    // Dimensione del dato
    localparam SIZE_8 = 2'b00;
    localparam SIZE_16 = 2'b01;
    localparam SIZE_32 = 2'b10;

    // Tipo del dato
    localparam UNSIGNED = 2'b00;
    localparam SIGNED = 2'b01;
    localparam FLOAT32 = 2'b10;

    // Ordinamento dei byte
    localparam ABCD = 2'b00;
    localparam CDAB = 2'b01;
    localparam BADC = 2'b10;
    localparam DCBA = 2'b11;

    // Device Under Test
    measurement_extractor_and_writer dut(
        .clk(clk),
        .rst(rst),
        .frame_in(frame_in),
        .config_in(config_in),
        .address_in(address_in),
        .payload_rd(payload_rd),
        .mem_wr(mem_wr),
        .bram_data(bram_data),
        .bram_address(bram_address),
        .bram_wr_en(bram_wr_en),
        .payload_done(payload_done)
    );

    // Generazione clock a 100 MHz
    initial begin
        clk = 1'b0;
        forever #5 clk = ~clk;
    end

    // Modello BRAM sincrona
    always @(posedge clk) begin
        if (bram_wr_en) begin
            bram[bram_address] <= bram_data;
            writes <= writes + 1;
        end
    end

    // Verifica dei segnali di controllo
    task check_control;

        input expected_wr_en;
        input expected_done;

        begin
            if (bram_wr_en !== expected_wr_en ||
                payload_done !== expected_done) begin

                $display("[ERROR] Test %0d - Controllo errato", tests);
                $display("bram_wr_en: atteso %b, ottenuto %b",
                    expected_wr_en, bram_wr_en);
                $display("payload_done: atteso %b, ottenuto %b",
                    expected_done, payload_done);

                errors = errors + 1;
            end
        end

    endtask

    // Simulazione di una transazione completa
    task execute_transaction;

        input [247:0] frame;
        input [7:0] conf;
        input [6:0] address;
        input [33:0] expected_data;

        integer previous_writes;
        integer previous_errors;

        begin
            tests = tests + 1;
            previous_writes = writes;
            previous_errors = errors;

            // Simulazione RX_SUCCESS
            @(negedge clk);

            frame_in = frame;
            config_in = conf;
            address_in = address;
            payload_rd = 1'b1;
            mem_wr = 1'b1;

            // LOAD
            @(negedge clk);
            check_control(1'b0, 1'b0);

            // WRITE
            @(negedge clk);
            check_control(1'b1, 1'b0);

            // Modifica degli ingressi dopo l'acquisizione
            frame_in = ~frame;
            config_in = ~conf;
            address_in = ~address;

            #1;

            // Verifica indirizzo
            if (bram_address !== address) begin
                $display("[ERROR] Test %0d - Indirizzo errato", tests);
                errors = errors + 1;
            end

            // Verifica dato
            if (bram_data !== expected_data) begin
                $display("[ERROR] Test %0d - Dato errato", tests);
                $display("Atteso: %h", expected_data);
                $display("Ottenuto: %h", bram_data);
                errors = errors + 1;
            end

            // DONE
            @(negedge clk);
            check_control(1'b0, 1'b1);

            // Verifica contenuto BRAM
            if (bram[address] !== expected_data) begin
                $display("[ERROR] Test %0d - BRAM errata", tests);
                errors = errors + 1;
            end

            // Ritorno in IDLE
            @(posedge clk);
            payload_rd <= 1'b0;
            mem_wr <= 1'b0;

            @(negedge clk);
            check_control(1'b0, 1'b0);

            // Verifica singola scrittura
            if (writes !== previous_writes + 1) begin
                $display("[ERROR] Test %0d - Numero scritture errato", tests);
                errors = errors + 1;
            end

            if (errors == previous_errors)
                $display("[PASS] Test %0d", tests);

        end

    endtask

    // Sequenza di test
    initial begin

        // Inizializzazione
        rst = 1'b1;
        frame_in = 248'b0;
        config_in = 8'b0;
        address_in = 7'b0;
        payload_rd = 1'b0;
        mem_wr = 1'b0;

        errors = 0;
        tests = 0;
        writes = 0;

        // Test 1 - Reset
        tests = tests + 1;

        #12;
        check_control(1'b0, 1'b0);

        @(negedge clk);
        rst = 1'b0;

        // Test 2 - Solo payload_rd
        tests = tests + 1;

        payload_rd = 1'b1;
        mem_wr = 1'b0;

        repeat (5) begin
            @(negedge clk);
            check_control(1'b0, 1'b0);
        end

        // Test 3 - Solo mem_wr
        tests = tests + 1;

        payload_rd = 1'b0;
        mem_wr = 1'b1;

        repeat (5) begin
            @(negedge clk);
            check_control(1'b0, 1'b0);
        end

        mem_wr = 1'b0;

        // Test 4 - Modbus unsigned 16 bit
        execute_transaction(
            248'h0103021234AABB,
            {MODBUS_AURORA_DATA, SIZE_16, UNSIGNED, ABCD},
            7'd0,
            {UNSIGNED, 32'h00001234}
        );

        // Test 5 - Modbus signed negativo
        execute_transaction(
            248'h010302FF9CAABB,
            {MODBUS_AURORA_DATA, SIZE_16, SIGNED, ABCD},
            7'd1,
            {SIGNED, 32'hFFFFFF9C}
        );

        // Test 6 - Modbus 32 bit ABCD
        execute_transaction(
            248'h01030412345678AABB,
            {MODBUS_AURORA_DATA, SIZE_32, UNSIGNED, ABCD},
            7'd2,
            {UNSIGNED, 32'h12345678}
        );

        // Test 7 - Modbus 32 bit CDAB
        execute_transaction(
            248'h01030456781234AABB,
            {MODBUS_AURORA_DATA, SIZE_32, UNSIGNED, CDAB},
            7'd3,
            {UNSIGNED, 32'h12345678}
        );

        // Test 8 - Modbus 32 bit BADC
        execute_transaction(
            248'h01030434127856AABB,
            {MODBUS_AURORA_DATA, SIZE_32, UNSIGNED, BADC},
            7'd4,
            {UNSIGNED, 32'h12345678}
        );

        // Test 9 - Modbus 32 bit DCBA
        execute_transaction(
            248'h01030478563412AABB,
            {MODBUS_AURORA_DATA, SIZE_32, UNSIGNED, DCBA},
            7'd5,
            {UNSIGNED, 32'h12345678}
        );

        // Test 10 - Aurora Float32 (230.0)
        execute_transaction(
            248'h000643660000AABB,
            {MODBUS_AURORA_DATA, SIZE_32, FLOAT32, ABCD},
            7'd6,
            {FLOAT32, 32'h43660000}
        );

        // Test 11 - Aurora stato globale
        execute_transaction(
            248'h000602030405AABB,
            {AURORA_GLOBAL_STATE, SIZE_8, UNSIGNED, ABCD},
            7'd7,
            {UNSIGNED, 32'h00000006}
        );

        // Test 12 - Aurora allarme
        execute_transaction(
            248'h000602030405AABB,
            {MODBUS_AURORA_DATA, SIZE_8, UNSIGNED, ABCD},
            7'd8,
            {UNSIGNED, 32'h00000005}
        );

        // Test 13 - SunnyNet unsigned 16 bit
        execute_transaction(
            248'h3412AABB16,
            {SUNNYNET_DATA, SIZE_16, UNSIGNED, DCBA},
            7'd9,
            {UNSIGNED, 32'h00001234}
        );

        // Test 14 - SunnyNet stato
        execute_transaction(
            248'h07AABB16,
            {SUNNYNET_DATA, SIZE_8, UNSIGNED, DCBA},
            7'd10,
            {UNSIGNED, 32'h00000007}
        );

        // Test 15 - SunnyNet allarme
        execute_transaction(
            248'h03AABB16,
            {SUNNYNET_DATA, SIZE_8, UNSIGNED, DCBA},
            7'd11,
            {UNSIGNED, 32'h00000003}
        );

        // Test 16 - Signed 8 bit minimo
        execute_transaction(
            248'h80AABB,
            {MODBUS_AURORA_DATA, SIZE_8, SIGNED, ABCD},
            7'd12,
            {SIGNED, 32'hFFFFFF80}
        );

        // Test 17 - Signed 16 bit minimo
        execute_transaction(
            248'h8000AABB,
            {MODBUS_AURORA_DATA, SIZE_16, SIGNED, ABCD},
            7'd13,
            {SIGNED, 32'hFFFF8000}
        );

        // Test 18 - Unsigned 32 bit massimo
        execute_transaction(
            248'hFFFFFFFFAABB,
            {MODBUS_AURORA_DATA, SIZE_32, UNSIGNED, ABCD},
            7'd127,
            {UNSIGNED, 32'hFFFFFFFF}
        );

        // Test 19 - Valore nullo e sovrascrittura
        execute_transaction(
            248'h00000000AABB,
            {MODBUS_AURORA_DATA, SIZE_32, UNSIGNED, ABCD},
            7'd0,
            {UNSIGNED, 32'h00000000}
        );

        // Test 20 - Signed 16 bit little-endian
        execute_transaction(
            248'h9CFFAABB16,
            {SUNNYNET_DATA, SIZE_16, SIGNED, DCBA},
            7'd14,
            {SIGNED, 32'hFFFFFF9C}
        );

        // Test 21 - Reset asincrono durante WRITE
        tests = tests + 1;

        @(negedge clk);

        frame_in = 248'h1234AABB;
        config_in = {MODBUS_AURORA_DATA, SIZE_16, UNSIGNED, ABCD};
        address_in = 7'd15;
        payload_rd = 1'b1;
        mem_wr = 1'b1;

        // LOAD
        @(negedge clk);

        // WRITE
        @(negedge clk);
        check_control(1'b1, 1'b0);

        // Reset prima della scrittura
        #2;
        rst = 1'b1;
        payload_rd = 1'b0;
        mem_wr = 1'b0;

        #1;
        check_control(1'b0, 1'b0);

        @(negedge clk);
        rst = 1'b0;

        repeat (3) begin
            @(negedge clk);
            check_control(1'b0, 1'b0);
        end

        // Verifica scritture complessive
        if (writes !== 17) begin
            $display("[ERROR] Numero totale scritture errato");
            errors = errors + 1;
        end

        // Report finale
        $display("----------------------------------------");
        $display("TESTBENCH COMPLETATO");
        $display("Test eseguiti: %0d", tests);
        $display("Scritture BRAM: %0d", writes);
        $display("Errori: %0d", errors);

        if (errors == 0)
            $display("RESULT: PASS");
        else
            $display("RESULT: FAIL");

        $display("----------------------------------------");

        $finish;

    end

endmodule