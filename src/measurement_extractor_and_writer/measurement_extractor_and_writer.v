module measurement_extractor_and_writer(
    input wire clk, rst,
    input wire [247:0] frame_in,
    input wire [7:0] config_in,
    input wire [6:0] address_in,
    input wire payload_rd, mem_wr,
    output wire [33:0] bram_data,
    output wire [6:0] bram_address,
    output wire bram_wr_en, payload_done
    );
    
    wire en;
    wire [247:0] frame;
    wire [7:0] conf;
    
    measurement_controller controller(
    .clk(clk),
    .rst(rst),
    .payload_rd(payload_rd),
    .mem_wr(mem_wr),
    .en(en),
    .bram_wr_en(bram_wr_en),
    .payload_done(payload_done)
    );
    
    measurement_registers registers(
    .clk(clk),
    .rst(rst),
    .en(en),
    .frame_in(frame_in),
    .config_in(config_in),
    .address_in(address_in),
    .frame(frame),
    .conf(conf),
    .address(bram_address)
    );
    
    measurement_extractor extractor(
    .frame(frame),
    .conf(conf),
    .bram_data(bram_data)
    );
        
endmodule
