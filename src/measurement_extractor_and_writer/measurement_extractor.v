module measurement_extractor(
    input wire [247:0] frame,
    input wire [7:0] conf,
    output wire [33:0] bram_data
);

    wire [1:0] data_pos;
    wire [1:0] data_size;
    wire [1:0] data_type;
    wire [1:0] data_order;

    wire [31:0] raw;
    wire [31:0] value;

    // Decodifica della configurazione
    assign data_pos = conf[7:6];
    assign data_size = conf[5:4];
    assign data_type = conf[3:2];
    assign data_order = conf[1:0];

    // Estrazione del dato
    data_selector selector(
        .frame(frame),
        .data_pos(data_pos),
        .raw(raw)
    );

    // Riordinamento e normalizzazione
    data_formatter formatter(
        .raw(raw),
        .data_size(data_size),
        .data_type(data_type),
        .data_order(data_order),
        .value(value)
    );

    // Composizione della parola da 34 bit
    assign bram_data = {data_type, value};

endmodule