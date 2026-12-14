module spi_bus #(parameter int HALF_PERIOD = 250)
	(reset, clk_in, start, Done, clk_out, cs, Din, Dout);
	// Input reset and clock
	input logic reset, clk_in;
	// Start signal
	input logic start;
	// Data in to xfer out
	input logic [15:0] Din;
	// SPI Signals:
	// Controller out -> sensor in
	output logic Dout;
	// Chip select and clock line to sensor
	output logic cs, clk_out, Done;
	
	logic ready_conn;
	logic start_dp_conn;
	logic done_dp_conn;
	
	
	// Controller
	spi_controller control(.clk(clk_in), .reset(reset), .ready(ready_conn), .Start(start), .start_dp(start_dp_conn), .Done(Done), .done_dp(done_dp_conn));
	// Datapath
	spi_datapath #(.HALF_PERIOD(HALF_PERIOD)) data(.clk_in(clk_in), .reset(reset), .start(start_dp_conn), .ready(ready_conn), .done(done_dp_conn), .Din_out(Din), .Dout(Dout), .cs(cs), .clk_out(clk_out));

endmodule
