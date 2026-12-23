module measurement_registers(
    input wire clk, rst,
    input wire en,
    input wire [247:0] frame_in,
    input wire [7:0] config_in,
    input wire [6:0] address_in,
    output wire [247:0] frame,
    output wire [7:0] conf,
    output wire[6:0] address
    );
    
    parametric_enabled_register #(.WIDTH(248)) frame_register (
    .clk(clk),
    .rst(rst),
    .en(en),
    .data_in(frame_in),
    .data_out(frame)
    );
    
    parametric_enabled_register#(.WIDTH(8)) config_register (
    .clk(clk),
    .rst(rst),
    .en(en),
    .data_in(config_in),
    .data_out(conf)
    );
    
    parametric_enabled_register#(.WIDTH(7)) address_register (
    .clk(clk),
    .rst(rst),
    .en(en),
    .data_in(address_in),
    .data_out(address)
    );
    
endmodule
