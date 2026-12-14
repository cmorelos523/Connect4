module spi_datapath #(parameter int HALF_PERIOD = 250) 
	(clk_in, reset, start, ready, done, Din_out, Dout, cs, clk_out);
	
	input logic clk_in, reset;
	// Controller signals
	input logic start;
	output logic ready, done;
	// SPI communication lines
	// Parallel data input
	input logic [15:0] Din_out;
	// Serialized Data to be transmitted out: MOSI
	output logic Dout;
	// Chip select and clock lines
	output logic cs, clk_out;
	
	enum {
		Wait,
		Setup,
		Hold,
		Cs_Hold,
		Cs_High,
		Done_St
	} ps, ns;

	logic [15:0] shift_reg;
	logic [3:0] bit_cnt;
	logic [9:0] tick_cnt;
	logic spi_tick;

	assign spi_tick = (tick_cnt == (HALF_PERIOD - 1));

	// Next-state logic
	always_comb begin
		ns = ps;
		case (ps)
			Wait:
				if (start)
					ns = Setup;

			Setup:
				if (spi_tick)
					ns = Hold;

			Hold:
				if (spi_tick) begin
					if (bit_cnt == 4'd15)
						ns = Cs_Hold;
					else
						ns = Setup;
				end

			Cs_Hold:
				if (spi_tick)
					ns = Cs_High;

			Cs_High:
				if (spi_tick)
					ns = Done_St;

			Done_St:
				ns = Wait;
		endcase
	end

	// Status outputs
	assign ready = (ps == Wait);
	assign done  = (ps == Done_St);

	// Datapath and SPI outputs
	always_ff @(posedge clk_in) begin
		if (reset) begin
			ps        <= Wait;
			shift_reg <= 16'd0;
			bit_cnt   <= 4'd0;
			tick_cnt  <= 10'd0;
			Dout      <= 1'b0;
			cs        <= 1'b1;
			clk_out   <= 1'b0;
		end
		else begin
			ps <= ns;

			case (ps)
				Wait: begin
					cs       <= 1'b1;
					clk_out  <= 1'b0;
					Dout     <= 1'b0;
					tick_cnt <= 10'd0;
					if (start) begin
						shift_reg <= Din_out;
						Dout      <= Din_out[15];
						bit_cnt   <= 4'd0;
						cs        <= 1'b0;
					end
				end

				Setup: begin
					if (spi_tick) begin
						tick_cnt <= 10'd0;
						clk_out  <= 1'b1;
					end
					else begin
						tick_cnt <= tick_cnt + 10'd1;
					end
				end

				Hold: begin
					if (spi_tick) begin
						tick_cnt <= 10'd0;
						clk_out  <= 1'b0;
						if (bit_cnt != 4'd15) begin
							shift_reg <= {shift_reg[14:0], 1'b0};
							Dout      <= shift_reg[14];
							bit_cnt   <= bit_cnt + 4'd1;
						end
					end
					else begin
						tick_cnt <= tick_cnt + 10'd1;
					end
				end

				Cs_Hold: begin
					if (spi_tick) begin
						tick_cnt <= 10'd0;
						cs       <= 1'b1;
						Dout     <= 1'b0;
					end
					else begin
						tick_cnt <= tick_cnt + 10'd1;
					end
				end

				Cs_High: begin
					if (spi_tick)
						tick_cnt <= 10'd0;
					else
						tick_cnt <= tick_cnt + 10'd1;
				end

				Done_St: begin
					tick_cnt <= 10'd0;
				end
			endcase
		end
	end
endmodule

module spi_datapath_testbench();
	logic clk_in, reset;
	logic start;
	logic ready, done;
	logic [15:0] Din_out;
	logic Dout;
	logic cs, clk_out;
	
	spi_datapath dut(clk_in, reset, start, ready, done, Din_out, Dout, cs, clk_out);
	
	// Clock
	parameter clk_period = 100;
	initial begin
		clk_in <= 0;
		forever #(clk_period / 2) clk_in <= ~clk_in;
	end
	
	// Tests
	initial begin
		// 1. Reset puts the machine in the waiting state and stays there
		reset <= 1; start <= 0;
		Din_out <= 16'hAA0F;							@(posedge clk_in);
		reset <= 0;						repeat(4)	@(posedge clk_in);
		
		// 2. Asserting start begins operation
		start <= 1;						repeat(5)	@(posedge clk_in);
		
		// 3. Changing Din halfway does not change the result
		Din_out <= 5'b11111;							@(posedge clk_in);
		start <= 0;						repeat(50)	@(posedge clk_in);
		
		$stop;
	end
endmodule
	