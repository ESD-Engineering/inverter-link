module data_selector(
    input wire [247:0] frame,
    input wire [1:0] data_pos,
    output reg [31:0] raw
);
    localparam MODBUS_AURORA_DATA = 2'b00;
    localparam SUNNYNET_DATA = 2'b01;
    localparam AURORA_GLOBAL_STATE = 2'b10;

    always @(frame or data_pos) begin
        case (data_pos)
            MODBUS_AURORA_DATA: raw = frame[47:16];
            SUNNYNET_DATA: raw = frame[55:24];
            AURORA_GLOBAL_STATE: raw = frame[79:48];
            default: raw = 32'b0;
        endcase
    end

endmodule