`timescale 1ns / 1ps

module baud_rate_generator_tb;
    
    localparam N = 13;
    
    reg clk;
    reg rst;
    reg enable;
    reg [N - 1 : 0] count_limit;
    
    wire sample_tick;
    
    integer err_cnt = 0;
    
    localparam [N - 1 : 0] COUNT_1200  = 13'd5208,  // 0x1458, bps = 1200
                           COUNT_9600  = 13'd651,   // 0x028B, bps = 9600
                           COUNT_19200 = 13'd326,   // 0x0146, bps = 19200
                           COUNT_38400 = 13'd163;   // 0x00A3, bps = 38400

    // Istanza DUT
    baud_rate_generator #(.N(13)) DUT ( .clk(clk), .rst(rst), .count_limit(count_limit), .enable(enable),
                                                    .sample_tick(sample_tick) );
    
    // Generazione del clock: 10 ns (100MHz)
    initial clk = 1'b0;
    always #5 clk = ~clk;
    
    // Log testuale continuo su variazioni di count_value o sample_tick
    initial begin
        $monitor("t=%0t ns | rst=%b en=%b | count_value=%0d (limit=%0d) | sample_tick=%b",
                 $time, rst, enable, DUT.count_value, count_limit, sample_tick);
    end
    
    // Riarmo il contatore su negedge clk con il nuovo count_limit e verifico dall'inizio
    // num_ticks impulsi consecutivi: assenza di tick anticipati, sample_tick=1 al ciclo
    // exp_cycles - 1 (uscita combinatoria su count_limit - 1) e azzeramento al ciclo successivo.
    task check_from_start;
        input [255:0] name;         // Etichetta del test
        input [N-1:0] limit;        // Valore count_limit da applicare
        input integer exp_cycles;   // Cicli attesi per il primo tick e tra tick successivi
        input integer num_ticks;    // Quanti tick consecutivi verificare
        integer cycles;
        integer t;
        begin
            // Riamo pulito su negedge clk: count_value va a 0 e poi parte con il nuovo limit
            @(negedge clk);
            enable = 1'b0;
            count_limit = limit;
            @(negedge clk);
            enable = 1'b1;
            
            for (t = 1; t <= num_ticks; t = t + 1) begin
                cycles = 0;
                
                // Cicli da 1 a exp_cycles - 2: sample_tick deve sempre essere a 0
                if (exp_cycles > 1) begin
                    repeat (exp_cycles - 2) begin
                        @(posedge clk);
                        #1;             // Ritardo di sicurezza per evitare cambiamenti nello stesso momento del clock
                        cycles = cycles + 1;
                        if (sample_tick != 1'b0) begin
                            $display("[ERR] %0s tick#%0d | sample_tick anticipato al ciclo %0d (count_value=%0d)",
                                     name, t, cycles, DUT.count_value);
                            err_cnt = err_cnt + 1;
                        end
                    end
                end
                
                // Fronte exp_cycles - 1: count_value == count_limit - 1 -> sample_tick deve essere 1
                @(posedge clk);
                #1;
                cycles = cycles + 1;
                if (sample_tick != 1'b1) begin
                    $display("[ERR] %0s tick#%0d | atteso sample_tick=1 al ciclo %0d, letto %b (count_value=%0d)",
                             name, t, cycles, sample_tick, DUT.count_value);
                    err_cnt = err_cnt + 1;
                end else begin
                    $display("[PASS] %0s tick#%0d | sample_tick=1 al ciclo %0d (count_value=%0d)",
                             name, t, cycles, DUT.count_value);
                end
                
                // Fronte esattamente a exp_cycles: count_value si azzera e sample_tick torna a 0
                @(posedge clk);
                #1;
                if (sample_tick != 1'b0) begin
                    $display("[ERR] %0s tick#%0d | sample_tick non azzerato dopo il ciclo %0d (count_value=%0d)",
                             name, t, exp_cycles, DUT.count_value);
                    err_cnt = err_cnt + 1;
                end
            end
        end
    endtask
    
    initial begin
        // Initi e reset
        rst = 1'b1;
        enable = 1'b0;
        count_limit = COUNT_9600;
        #20;
        rst = 1'b0;
        
        // Test 1: enable basso: nessun tick
        repeat (100) @(posedge clk);
        #1;
        if (sample_tick != 1'b0) begin
            $display("[FAIL] Enable basso con sample_tick alto | count_value=%0d", DUT.count_value);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Enable basso | count_value=%0d", DUT.count_value);
        end
    
    
        // Test 2: controllo dei 4 count_limit (1200, 9600, 19200, 38400 bps a 100 MHz, oversampling x16)
        enable = 1'b1;
        check_from_start("1200 bps",  COUNT_1200,  COUNT_1200,  2);
        check_from_start("9600 bps",  COUNT_9600,  COUNT_9600,  2);
        check_from_start("19200 bps", COUNT_19200, COUNT_19200, 2);
        check_from_start("38400 bps", COUNT_38400, COUNT_38400, 2);
    
        // Test 3: disabulitazione a metà conteggio
        repeat (80) @(posedge clk);
        enable = 1'b0;
        repeat (20) @(posedge clk);
        #1;
        if (sample_tick != 1'b0 || DUT.count_value != 0) begin
            $display("[FAIL] Disabilitazione non pulita | sample_tick=%b count_value=%0d",
                     sample_tick, DUT.count_value);
            err_cnt = err_cnt + 1;
        end else begin
            $display("[PASS] Disabilitazione | count_value=%0d", DUT.count_value);
        end

        if (err_cnt == 0) $display("ALL TESTS PASSED");
        else              $display("TESTS FAILED: %0d errors", err_cnt);

        $finish;    
    end
endmodule



