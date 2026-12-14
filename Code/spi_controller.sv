module spi_controller(clk, reset, ready, Start, start_dp, Done, done_dp);
	input logic clk, reset;
	// Control signals
	// ready is the datapath's signal letting the controller know that it can begin transmission on request
	// Done is the module's status signal
	// done_dp is the signal from the datapath letting the controller know that it finished transmitting everything out
	// Similarly, Start is the module's signal to begin transmission
	// start_dp is the controller's signal to the datapath
	input logic ready;
	input logic Start;
	output logic start_dp;
	input logic done_dp;
	output logic Done;
	
	enum {Load_D, Xfer} ps, ns;
	
	// Controller FSM
	always_comb begin
		case (ps)
			Load_D:
				if (Start & ready)
					ns = Xfer;
				else
					ns = Load_D;
			
			Xfer:
				if (done_dp)
					ns = Load_D;
				else
					ns = Xfer;
		endcase
	end
	
	// start_dp is only asserted when we are in the waiting state (Load_D) and Start is asserted
	assign start_dp = (ps == Load_D) & Start & ready;
	
	// Done is directly connected to the datapath's signal
	assign Done = done_dp;
	
	always_ff @(posedge clk) begin
		if (reset) begin
			ps <= Load_D;
		end
		else
			ps <= ns;
	end
	
endmodule
				
	
module spi_controller_testbench();
	logic clk, reset;
	logic ready;
	logic Start;
	logic start_dp;
	logic done_dp;
	logic Done;

	spi_controller dut(clk, reset, ready, Start, start_dp, Done, done_dp);
	
	// Clock set up
	parameter clk_period = 100;
	initial begin
		clk <= 0;
		forever #(clk_period / 2) clk <= ~clk;
	end
	
	// Tests
	initial begin
		// 1. Controller starts at Load_D and only transitions when start is asserted and datapath is ready
		reset <= 1; Start <= 0; 
		ready <= 0; done_dp <= 0;			@(posedge clk);
		reset <= 0;								@(posedge clk);
		Start <= 1;				repeat(4)	@(posedge clk);
		ready <= 1;				repeat(4)	@(posedge clk);
		
		// 2. Controller in the Xfer state, waits for done and ready signals from the datapath to transition back to waiting state (Load_A)
		Start <= 0; ready <= 0;				@(posedge clk);
													@(posedge clk);
		done_dp <= 1;			repeat(4)	@(posedge clk);
		ready <= 1;				repeat(4)	@(posedge clk);
		
		$stop;
	end
endmodule
		
		
		
		
		
		
		
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	
	