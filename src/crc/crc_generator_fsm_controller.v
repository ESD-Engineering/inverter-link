// Macchina a stati del crc_generator. 
module crc_generator_fsm_controller(
    input wire clk, rst, start, hit_8, hit_len, 
    output reg en_len, en_xor, en_shift, finish, en_save_crc, en_save_data, clear, en_8
    );
    
    // Definiamo dei parametri per gli stati. 
   parameter IDLE            = 3'b000,
          XOR_LOGIC       = 3'b001,
          CHECK_AND_SHIFT = 3'b010,
          FINISHED        = 3'b011,
          WAIT_BYTE       = 3'b100,
          LOAD_BYTE       = 3'b101;
    
    // Definiamo dei reg interni per state e state_next
    reg[2:0] state, state_next; 
    
    // Memorizzazione dello stato.
    always @(posedge clk, posedge rst)
        if(rst==1'b1) state <= IDLE; 
        else state <= state_next; 
        
    // Stato successivo. 
    always @(state, start, hit_8, hit_len)
    case(state)
        IDLE:
            if(start == 1'b1)
                state_next = XOR_LOGIC;
            else
                state_next = IDLE;

        XOR_LOGIC:
            state_next = CHECK_AND_SHIFT;

        CHECK_AND_SHIFT:
            if(hit_8 && hit_len)
                state_next = FINISHED;
            else if(hit_8)
                state_next = WAIT_BYTE;
            else
                state_next = CHECK_AND_SHIFT;

        WAIT_BYTE:
            state_next = LOAD_BYTE;

        LOAD_BYTE:
            state_next = XOR_LOGIC;

        FINISHED:
            if(start==1'b1) state_next=IDLE; 
            else state_next = FINISHED; 

        default:
            state_next = IDLE;
    endcase
    
    // Uscite. 
   
    always @(state, start)
        case(state)
            IDLE: begin
                en_len = 1'b0;
                en_xor = 1'b0;
                en_shift = 1'b0;
                finish = 1'b0;
                en_save_crc = 1'b0;
                en_save_data = start;
                clear = !start;
                en_8 = 1'b0;
            end
    
            XOR_LOGIC: begin
                en_len = 1'b1;
                en_xor = 1'b1;
                en_shift = 1'b0;
                finish = 1'b0;
                en_save_crc = 1'b1;
                en_save_data = 1'b0;
                clear = 1'b0;
                en_8 = 1'b0;
            end
    
            CHECK_AND_SHIFT: begin
                en_len = 1'b0;
                en_xor = 1'b0;
                en_shift = 1'b1;
                finish = 1'b0;
                en_save_crc = 1'b1;
                en_save_data = 1'b0;
                clear = 1'b0;
                en_8 = 1'b1;
            end
    
            WAIT_BYTE: begin
                en_len = 1'b0;
                en_xor = 1'b0;
                en_shift = 1'b0;
                finish = 1'b0;
                en_save_crc = 1'b0;
                en_save_data = 1'b0;
                clear = 1'b0;
                en_8 = 1'b0;
            end
    
            LOAD_BYTE: begin
                en_len = 1'b0;
                en_xor = 1'b0;
                en_shift = 1'b0;
                finish = 1'b0;
                en_save_crc = 1'b0;
                en_save_data = 1'b1;
                clear = 1'b0;
                en_8 = 1'b0;
            end
    
            FINISHED: begin
                en_len = 1'b0;
                en_xor = 1'b0;
                en_shift = 1'b0;
                finish = 1'b1;
                en_save_crc = 1'b0;
                en_save_data = 1'b0;
                clear = 1'b0;
                en_8 = 1'b0;
            end
    
            default: begin
                en_len = 1'b0;
                en_xor = 1'b0;
                en_shift = 1'b0;
                finish = 1'b0;
                en_save_crc = 1'b0;
                en_save_data = 1'b0;
                clear = 1'b0;
                en_8 = 1'b0;
            end
        endcase
            
    
endmodule
