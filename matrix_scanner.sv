module matrix_scanner #(parameter int ROW_CYCLES = 50_000)(
	input logic clk,
	input logic reset,
	// fb[row][col]: 1 turns that LED on
	input logic [7:0][7:0] fb,
	// Column and row pins
	output logic [7:0] cathodes, 
	output logic [7:0] anodes    
);

	logic [15:0] tick_cnt;
	logic [2:0] row_idx;
	logic [2:0] next_row;

	assign next_row = row_idx + 3'd1;

	always_ff @(posedge clk) begin
		if (reset) begin
			tick_cnt <= 16'd0;
			row_idx <= 3'd0;
			// All rows and columns off
			cathodes <= 8'hFF;
			anodes <= 8'h00;
		end
		else if (tick_cnt == (ROW_CYCLES - 1)) begin
			tick_cnt <= 16'd0;
			row_idx <= next_row;
			cathodes <= ~(8'b0000_0001 << next_row);
			anodes <= fb[next_row];
		end
		else begin
			tick_cnt <= tick_cnt + 16'd1;
			cathodes <= ~(8'b0000_0001 << row_idx);
			anodes <= fb[row_idx];
		end
	end

endmodule


module matrix_scanner_testbench();
	logic clk, reset;
	logic [7:0][7:0] fb;
	logic [7:0] cathodes, anodes;
	
	matrix_scanner #(.ROW_CYCLES(4)) dut(clk, reset, fb, cathodes, anodes);

	// Clock setup
	parameter CLOCK_PERIOD = 100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD / 2) clk <= ~clk;
	end

	// Tests
	initial begin
		fb[0] = 8'b1100_0000;
		fb[1] = 8'b1100_0000;
		fb[2] = 8'b0011_0000;
		fb[3] = 8'b0011_0000;
		fb[4] = 8'b0000_1100;
		fb[5] = 8'b0000_1100;
		fb[6] = 8'b0000_0011;
		fb[7] = 8'b0000_0011;

		reset <= 1;              @(posedge clk);
		
		// Test 1: Scans all 8 rows and wraps back to row 0
		reset <= 0; repeat(40)   @(posedge clk); 

		$stop;
	end
endmodule