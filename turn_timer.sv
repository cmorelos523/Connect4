module turn_timer #(parameter int ONE_SEC_CYCLES = 50_000_000)(
	input logic clk,
	input logic reset,
	// Signal to reload timer at the start of each turn
	input logic load,
	// Count down enable
	input logic enable,
	// Turn duration in seconds
	input logic [3:0] set_time,
	// Remaining seconds
	output logic [3:0] seconds, 
	output logic timeout
);

	logic [25:0] tick_cnt;
	logic [3:0] load_val;

	// If no time is assigned, default to 10 seconds
	assign load_val = (set_time == 4'd0) ? 4'd10 : set_time;
	assign timeout = (seconds == 4'd0);

	always_ff @(posedge clk) begin
		if (reset || load) begin
			seconds  <= load_val;
			tick_cnt <= 26'd0;
		end
		else if (enable && (seconds != 4'd0)) begin
			if (tick_cnt == (ONE_SEC_CYCLES - 1)) begin
				tick_cnt <= 26'd0;
				seconds  <= seconds - 4'd1;
			end
			else begin
				tick_cnt <= tick_cnt + 26'd1;
			end
		end
	end

endmodule


module turn_timer_testbench();
	logic clk, reset, load, enable;
	logic [3:0] set_time;
	logic [3:0] seconds;
	logic timeout;

	turn_timer #(.ONE_SEC_CYCLES(4)) dut(clk, reset, load, enable, set_time, seconds, timeout);
	
	// Clock set up
	parameter CLOCK_PERIOD = 100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD / 2) clk <= ~clk;
	end

	// Tests
	initial begin
		// Test 1: Reset with default timeout
		reset <= 1; load <= 1; enable <= 0; set_time <= 4'd0; 				@(posedge clk);
		reset <= 0; load <= 0; enable <= 1;                    repeat(50)	@(posedge clk);

		// Test 2: Load 3s and count all the way down to timeout
		set_time <= 4'd3; load <= 1; 					@(posedge clk);
		load <= 0; enable <= 1;      repeat(20) 	@(posedge clk);

		$stop;
	end
endmodule