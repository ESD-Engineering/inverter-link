// Il BRG genera un impulso di campionamento (sample_tick) ogni 1/(16*baud_rate) secondi.
// La frequenza degli impulsi varia in base al baud rate configurato per la comunicazione.
// La UART utilizza questi impulsi per campionare e trasmettere i bit.

module baud_rate_generator #(
// Il COUNT massimo si verifica con il baud rate minimo (1200 bps).
// COUNT = f_clock / (16 * baud_rate), considerando un oversampling x16.
// Con f_clock = 100 MHz e baud_rate = 1200:
// COUNT = 100.000.000 / (16 * 1200) = 5208.
// Per rappresentare 5208 sono necessari 13 bit (2^12 < 5208 < 2^13).
    parameter N = 13        
)(
    input clk, rst,                 // Clock e reset di sistema
    input [N-1:0] count_limit,
    input enable,                   // Indica il segnale di comunicazione attiva, derivante dal busy della fsm_ctrl
    
    output sample_tick              // Impulso ogni count_limit
);

    reg [N-1:0] count_value;
    wire [N-1:0] count_next;

    // Logica sequenziale aggiornamento contatore
    always @(posedge clk or posedge rst) begin
        if(rst) count_value <= 0;
        else if (!enable) count_value <= 0;
        else count_value <= count_next;
    end

    // Quando count_value raggiunge count_limit - 1:
    // - il contatore viene riportato a zero;
    // - sample_tick viene portato a 1 per un ciclo di clock.
    // In questo modo viene generato un impulso ogni COUNT cicli di clock.
    assign count_next = (count_value == (count_limit-1)) ? 0 : (count_value + 1);
    assign sample_tick = enable && (count_value == (count_limit-1)) ? 1'b1 : 1'b0;
endmodule