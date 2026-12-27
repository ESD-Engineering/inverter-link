module data_formatter(
    input wire [31:0] raw,
    input wire [1:0] data_size,
    input wire [1:0] data_type,
    input wire [1:0] data_order,
    output reg [31:0] value
);

    localparam SIZE_8 = 2'b00;
    localparam SIZE_16 = 2'b01;
    localparam SIZE_32 = 2'b10;

    localparam SIGNED = 2'b01;

    localparam ABCD = 2'b00;
    localparam CDAB = 2'b01;
    localparam BADC = 2'b10;
    localparam DCBA = 2'b11;

    reg [31:0] ordered_32;
    wire [15:0] ordered_16;

    wire signed_data;
    wire sign_8;
    wire sign_16;

    assign signed_data = (data_type == SIGNED);

    assign ordered_16 = data_order[1] ? {raw[7:0], raw[15:8]} : raw[15:0];

    assign sign_8 = signed_data & raw[7];
    assign sign_16 = signed_data & ordered_16[15];

    // Riordinamento a 32 bit
    always @(raw or data_order) begin
        case (data_order)
            ABCD: ordered_32 = raw;
            CDAB: ordered_32 = {raw[15:0], raw[31:16]};
            BADC: ordered_32 = {raw[23:16], raw[31:24], raw[7:0], raw[15:8]};
            DCBA: ordered_32 = {raw[7:0], raw[15:8], raw[23:16], raw[31:24]};
            default: ordered_32 = 32'b0;
        endcase
    end

    // Normalizzazione
    always @(raw or ordered_16 or ordered_32 or sign_8 or sign_16 or data_size) begin
        case (data_size)
            SIZE_8: value = {{24{sign_8}}, raw[7:0]};
            SIZE_16: value = {{16{sign_16}}, ordered_16};
            SIZE_32: value = ordered_32;
            default: value = 32'b0;
        endcase
    end

endmodule