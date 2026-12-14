module DE1_SoC #(parameter int ROW_CYCLES = 50_000, parameter int BLINK_CYCLES = 10_000_000, parameter int DROP_CYCLES = 4_000_000, parameter int ONE_SEC_CYCLES = 50_000_000)(
	input logic CLOCK_50,
	output logic [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5,
	output logic [9:0] LEDR,
	input logic [3:0] KEY,
	input logic [9:0] SW,
	output logic [35:0] GPIO_0
);

	// Synchronize buttons and reset
	logic reset;
	logic left_key, right_key, drop_key;

	user_input clean_res (.clk(CLOCK_50), .reset(1'b0), .user_key(SW[9]), .button_press(reset));
	user_input clean_key0 (.clk(CLOCK_50), .reset(reset), .user_key(~KEY[0]), .button_press(drop_key));
	user_input clean_key2 (.clk(CLOCK_50), .reset(reset), .user_key(~KEY[2]), .button_press(right_key));
	user_input clean_key3 (.clk(CLOCK_50), .reset(reset), .user_key(~KEY[3]), .button_press(left_key));

	// Connect 4 game
	logic [7:0][7:0] fb;
	logic current_player;
	logic [1:0] cursor_col;
	logic [1:0] winner;
	logic is_draw, game_over;
	logic [3:0] time_left;

	connect4_game #(.BLINK_CYCLES(BLINK_CYCLES), .DROP_CYCLES(DROP_CYCLES), .ONE_SEC_CYCLES(ONE_SEC_CYCLES)) game (
		.clk(CLOCK_50),
		.reset(reset),
		.left_key(left_key),
		.right_key(right_key),
		.drop_key(drop_key),
		.turn_time(SW[3:0]),
		.fb(fb),
		.current_player(current_player),
		.cursor_col(cursor_col),
		.winner(winner),
		.is_draw(is_draw),
		.game_over(game_over),
		.time_left(time_left)
	);

	// Matrix driver
	logic [7:0] cathodes, anodes;
	matrix_scanner #(.ROW_CYCLES(ROW_CYCLES)) display(.clk(CLOCK_50), .reset(reset), .fb(fb), .cathodes(cathodes), .anodes(anodes));

	// Cathodes mapping:
	// Rows 0-7, top to bottom
	assign GPIO_0[3:0]   = cathodes[3:0]; 
	assign GPIO_0[17:14] = cathodes[7:4]; 

	// Anodes mapping:
	// Cols 0-7, left to right
	assign GPIO_0[35:28] = {
		anodes[0], anodes[1], anodes[2], anodes[3],
		anodes[4], anodes[5], anodes[6], anodes[7]
	};

	// Status LEDs:
	// LEDR[3:0] -> cursor column indicator (left to right)
	// LEDR[8] = draw
	// LEDR[9] = winner found
	assign LEDR[3:0] = 4'b1000 >> cursor_col;
	assign LEDR[7:4] = 4'b0000;
	assign LEDR[8] = is_draw;
	assign LEDR[9] = (winner != 2'd0);

	// HEX display helper
	function automatic logic [6:0] seg7_digit(input logic [3:0] val);
		case (val)
			4'd0: seg7_digit = 7'b1000000;
			4'd1: seg7_digit = 7'b1111001;
			4'd2: seg7_digit = 7'b0100100;
			4'd3: seg7_digit = 7'b0110000;
			4'd4: seg7_digit = 7'b0011001;
			4'd5: seg7_digit = 7'b0010010;
			4'd6: seg7_digit = 7'b0000010;
			4'd7: seg7_digit = 7'b1111000;
			4'd8: seg7_digit = 7'b0000000;
			4'd9: seg7_digit = 7'b0010000;
			default: seg7_digit = 7'b1111111;
		endcase
	endfunction

	// HEX5-HEX4: countdown
	logic [3:0] tens_digit, ones_digit;
	assign tens_digit = (time_left >= 4'd10) ? 4'd1 : 4'd0;
	assign ones_digit = (time_left >= 4'd10) ? (time_left - 4'd10) : time_left;

	assign HEX5 = seg7_digit(tens_digit);
	assign HEX4 = seg7_digit(ones_digit);

	// Unused middle displays
	localparam logic [6:0] SEG_OFF = 7'b1111111;
	localparam logic [6:0] SEG_P   = 7'b0001100;
	localparam logic [6:0] SEG_d   = 7'b0100001;
	localparam logic [6:0] SEG_r   = 7'b0101111;
	assign HEX3 = SEG_OFF;
	assign HEX2 = SEG_OFF;

	// HEX1-HEX0: current player (P1/P2) or final result
	always_comb begin
		if (is_draw) begin
			HEX1 = SEG_d;
			HEX0 = SEG_r;
		end
		else if (winner == 2'd1) begin
			HEX1 = SEG_P;
			HEX0 = seg7_digit(4'd1);
		end
		else if (winner == 2'd2) begin
			HEX1 = SEG_P;
			HEX0 = seg7_digit(4'd2);
		end
		else begin
			HEX1 = SEG_P;
			HEX0 = current_player ? seg7_digit(4'd2) : seg7_digit(4'd1);
		end
	end

endmodule


module DE1_SoC_testbench();
	logic CLOCK_50;
	logic [6:0] HEX0, HEX1, HEX2, HEX3, HEX4, HEX5;
	logic [9:0] LEDR;
	logic [3:0] KEY;
	logic [9:0] SW;
	logic [35:0] GPIO_0;

	DE1_SoC #(.ROW_CYCLES(2), .BLINK_CYCLES(4), .DROP_CYCLES(2), .ONE_SEC_CYCLES(20)) dut (
		CLOCK_50, HEX0, HEX1, HEX2, HEX3, HEX4, HEX5, KEY, LEDR, SW, GPIO_0
	);

	// Clock set up
	parameter CLOCK_PERIOD = 100;
	initial begin
		CLOCK_50 <= 0;
		forever #(CLOCK_PERIOD / 2) CLOCK_50 <= ~CLOCK_50;
	end

	// Key press helpers so I dont have to type so much
	// Buttons held for many cycles to test user input 
	task automatic tap_left();
		KEY[3] <= 0; repeat(4) @(posedge CLOCK_50);
		KEY[3] <= 1; repeat(4) @(posedge CLOCK_50);
	endtask

	task automatic tap_right();
		KEY[2] <= 0; repeat(4) @(posedge CLOCK_50);
		KEY[2] <= 1; repeat(4) @(posedge CLOCK_50);
	endtask

	task automatic tap_drop();
		KEY[0] <= 0; repeat(4)  @(posedge CLOCK_50);
		KEY[0] <= 1; repeat(16) @(posedge CLOCK_50);
	endtask

	// Tests
	initial begin
		// Test 1: Reset with turn timer set to 5s
		KEY <= 4'b1111;
		SW  <= 10'b10_0000_0101; repeat(4) @(posedge CLOCK_50);
		SW[9] <= 0;              repeat(4) @(posedge CLOCK_50);

		// Test 2: Curos moves right then back left
		tap_right();
		tap_left();

		// Test 3: Actual gameplay. P1 goes nuts again and wins in col 0 while P2 desperately drops in col 1
		tap_drop();                  
		tap_right(); tap_drop();     
		tap_left();  tap_drop();     
		tap_right(); tap_drop();     
		tap_left();  tap_drop();     
		tap_right(); tap_drop();     
		tap_left();  tap_drop();     

											repeat(10) @(posedge CLOCK_50);
		$stop;
	end
endmodule