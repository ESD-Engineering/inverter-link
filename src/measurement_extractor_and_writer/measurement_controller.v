module measurement_controller(
    input wire clk, rst,
    input wire payload_rd, mem_wr,
    output wire en, bram_wr_en, payload_done
);

    localparam IDLE = 2'b00, LOAD = 2'b01, WRITE = 2'b10, DONE = 2'b11;

    reg [1:0] state, next_state;

    // Registro di stato
    always @(posedge clk or posedge rst) begin
        if (rst)
            state <= IDLE;
        else
            state <= next_state;
    end

    // Stato successivo
    always @(state or payload_rd or mem_wr) begin
        case (state)
            IDLE: begin
                if (payload_rd && mem_wr)
                    next_state = LOAD;
                else
                    next_state = IDLE;
            end

            LOAD: next_state = WRITE;

            WRITE: next_state = DONE;

            DONE: next_state = IDLE;

            default: next_state = IDLE;
        endcase
    end

    // Uscite di Moore
    assign en = (state == LOAD);
    assign bram_wr_en = (state == WRITE);
    assign payload_done = (state == DONE);

endmodule