module user_input(clk, reset, user_key, button_press);
	input logic clk, reset, user_key;
	output logic button_press;

	// Two DFFs in series for metastability
	logic DFF1, key_stable;

	always_ff @(posedge clk) begin
		if (reset) begin
			DFF1 <= 1'b0;
			key_stable <= 1'b0;
		end
		else begin
			DFF1 <= user_key;
			key_stable <= DFF1;
		end
	end

	// S0: button was released on the previous cycle
	// S1: button was held on the previous cycle
	enum {S0, S1} ps, ns;

	always_comb begin
		case (ps)
			S0:
				if (key_stable)
					ns = S1;
				 else 
					ns = S0;
			S1:
				if (key_stable)
					ns = S1;
				else 
					ns = S0;
		endcase
	end

	// Press is only reported on the cycle the button goes from released to pressed
	assign button_press = (ps == S0) & key_stable;

	always_ff @(posedge clk) begin
		if (reset)
			ps <= S0;
		else
			ps <= ns;
	end

endmodule



module user_input_testbench();
	logic clk, reset, user_key, button_press;

	user_input dut (clk, reset, user_key, button_press);

	// Clock setup
	parameter clock_period = 100;

	initial begin
		clk <= 0;
		forever #(clock_period / 2) clk <= ~clk;
	end 

	initial begin
		reset <= 1; user_key <= 0;	@(posedge clk);
		reset <= 0;						@(posedge clk);
											@(posedge clk);
						user_key <= 1;	@(posedge clk); // Async input goes high (press)
											@(posedge clk);
											@(posedge clk); // key_stable goes high, button_press pulses once
											@(posedge clk); // Button still held, button_press stays low
						user_key <= 0;	@(posedge clk); // Release
											@(posedge clk);
											@(posedge clk);
						user_key <= 1;	@(posedge clk); // Long hold, should still only pulse once
											@(posedge clk);
											@(posedge clk);
											@(posedge clk);
											@(posedge clk);
											@(posedge clk);
						user_key <= 0;	@(posedge clk);
											@(posedge clk);
											@(posedge clk);
		$stop;
	end

endmodule
