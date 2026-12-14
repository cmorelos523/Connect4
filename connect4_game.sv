module connect4_game #(parameter int BLINK_CYCLES = 10_000_000, parameter int DROP_CYCLES = 4_000_000,parameter int ONE_SEC_CYCLES = 50_000_000)(
	input logic clk,
	input logic reset,
	input logic left_key, right_key, drop_key,
	input logic [3:0] turn_time,
	output logic [7:0][7:0] fb,
	// 0 = P1, 1 = P2
	output logic current_player,
	output logic [1:0] cursor_col,
	// 0 = none, 1 = P1, 2 = P2
	output logic [1:0] winner,            
	output logic is_draw,
	output logic game_over,
	output logic [3:0] time_left
);

	// FSM states
	enum {AIM, DROP, CHECK, GAME_OVER} ps, ns;

	logic [3:0][3:0][1:0] board;
	logic [1:0] target_row;
	logic  col_full;
	logic [1:0] auto_col, auto_row;
	logic can_auto_drop;
	logic [1:0] drop_row, drop_target;
	logic [23:0] blink_cnt, drop_cnt;
	logic blink_on;
	logic drop_tick;
	logic [1:0] wd_winner;
	logic [3:0][3:0] wd_win_mask;
	logic wd_board_full;
	logic timer_enable, timer_load, timeout;

	win_detector wd(
		.board(board),
		.winner(wd_winner),
		.win_mask(wd_win_mask),
		.board_full(wd_board_full)
	);

	assign timer_enable = (ps == AIM);
	assign timer_load  = (ps == CHECK) && (wd_winner == 2'd0) && !wd_board_full;

	turn_timer #(.ONE_SEC_CYCLES(ONE_SEC_CYCLES)) timer(
		.clk(clk),
		.reset(reset),
		.load(timer_load),
		.enable(timer_enable),
		.set_time(turn_time),
		.seconds(time_left),
		.timeout(timeout)
	);

	assign drop_tick = (drop_cnt == (DROP_CYCLES - 1));
	assign game_over = (ps == GAME_OVER);

	// Find lowest empty slot in the currently selected column
	always_comb begin
		col_full   = 1'b0;
		target_row = 2'd0;
		if (board[3][cursor_col] == 2'd0)
			target_row = 2'd3;
		else if (board[2][cursor_col] == 2'd0)
			target_row = 2'd2;
		else if (board[1][cursor_col] == 2'd0)
			target_row = 2'd1;
		else if (board[0][cursor_col] == 2'd0)
			target_row = 2'd0;
		else
			col_full = 1'b1;
	end

	// Auto drop on timeout
	// Use column pointer if availble
	// If not, use leftmost open column
	always_comb begin
		can_auto_drop = 1'b1;
		if (!col_full) begin
			auto_col = cursor_col;
			auto_row = target_row;
		end
		else if (board[0][0] == 2'd0) begin
			auto_col = 2'd0;
			auto_row = (board[3][0] == 2'd0) ? 2'd3 :
			           (board[2][0] == 2'd0) ? 2'd2 :
			           (board[1][0] == 2'd0) ? 2'd1 : 2'd0;
		end
		else if (board[0][1] == 2'd0) begin
			auto_col = 2'd1;
			auto_row = (board[3][1] == 2'd0) ? 2'd3 :
			           (board[2][1] == 2'd0) ? 2'd2 :
			           (board[1][1] == 2'd0) ? 2'd1 : 2'd0;
		end
		else if (board[0][2] == 2'd0) begin
			auto_col = 2'd2;
			auto_row = (board[3][2] == 2'd0) ? 2'd3 :
			           (board[2][2] == 2'd0) ? 2'd2 :
			           (board[1][2] == 2'd0) ? 2'd1 : 2'd0;
		end
		else if (board[0][3] == 2'd0) begin
			auto_col = 2'd3;
			auto_row = (board[3][3] == 2'd0) ? 2'd3 :
			           (board[2][3] == 2'd0) ? 2'd2 :
			           (board[1][3] == 2'd0) ? 2'd1 : 2'd0;
		end
		else begin
			can_auto_drop = 1'b0;
			auto_col = 2'd0;
			auto_row = 2'd0;
		end
	end

	// Next state logic
	always_comb begin
		ns = ps;
		case (ps)
			AIM: begin
				if ((drop_key && !col_full) || (timeout && can_auto_drop))
					ns = DROP;
			end

			DROP: begin
				if (drop_tick && (drop_row == drop_target))
					ns = CHECK;
			end

			CHECK: begin
				if ((wd_winner != 2'd0) || wd_board_full)
					ns = GAME_OVER;
				else
					ns = AIM;
			end

			GAME_OVER: begin
				ns = GAME_OVER;
			end
		endcase
	end

	// State and datapath registers
	always_ff @(posedge clk) begin
		if (reset) begin
			ps             <= AIM;
			board          <= '0;
			current_player <= 1'b0;
			cursor_col     <= 2'd0;
			drop_row       <= 2'd0;
			drop_target    <= 2'd0;
			winner         <= 2'd0;
			is_draw        <= 1'b0;
			blink_cnt      <= 24'd0;
			blink_on       <= 1'b1;
			drop_cnt       <= 24'd0;
		end
		else begin
			ps <= ns;

			if (blink_cnt == (BLINK_CYCLES - 1)) begin
				blink_cnt <= 24'd0;
				blink_on <= ~blink_on;
			end
			else begin
				blink_cnt <= blink_cnt + 24'd1;
			end

			case (ps)
				AIM: begin
					drop_cnt <= 24'd0;
					if (drop_key && !col_full) begin
						drop_row <= 2'd0;
						drop_target <= target_row;
					end
					else if (timeout && can_auto_drop) begin
						cursor_col <= auto_col;
						drop_row <= 2'd0;
						drop_target <= auto_row;
					end
					else if (left_key && !right_key && cursor_col > 2'd0) begin
						cursor_col <= cursor_col - 2'd1;
					end
					else if (right_key && !left_key && cursor_col < 2'd3) begin
						cursor_col <= cursor_col + 2'd1;
					end
				end

				DROP: begin
					if (drop_tick) begin
						drop_cnt <= 24'd0;
						if (drop_row == drop_target)
							board[drop_target][cursor_col] <= current_player ? 2'd2 : 2'd1;
						else
							drop_row <= drop_row + 2'd1;
					end
					else begin
						drop_cnt <= drop_cnt + 24'd1;
					end
				end

				CHECK: begin
					if (wd_winner != 2'd0) begin
						winner <= wd_winner;
						is_draw <= 1'b0;
					end
					else if (wd_board_full) begin
						winner <= 2'd0;
						is_draw <= 1'b1;
					end
					else begin
						current_player <= ~current_player;
					end
				end

				GAME_OVER: ;
			endcase
		end
	end

	// Translation of 4x4 logical board into 8x8 pixel
	// Each token is 2x2
	always_comb begin
		fb = '0;
		for (int r = 0; r < 4; r++) begin
			for (int c = 0; c < 4; c++) begin
				logic cell_on;
				if ((ps == GAME_OVER) && (winner != 2'd0) && wd_win_mask[r][c])
					cell_on = blink_on;
				else if (board[r][c] != 2'd0)
					cell_on = 1'b1;
				else if ((ps == AIM) && !col_full && (r == 0) && (c == cursor_col))
					cell_on = blink_on;
				else if ((ps == DROP) && (r == drop_row) && (c == cursor_col))
					cell_on = 1'b1;
				else
					cell_on = 1'b0;

				fb[2*r][7 - 2*c]     = cell_on;
				fb[2*r][6 - 2*c]     = cell_on;
				fb[2*r + 1][7 - 2*c] = cell_on;
				fb[2*r + 1][6 - 2*c] = cell_on;
			end
		end
	end

endmodule


module connect4_game_testbench();
	logic clk, reset;
	logic left_key, right_key, drop_key;
	logic [3:0] turn_time;
	logic [7:0][7:0] fb;
	logic current_player;
	logic [1:0] cursor_col;
	logic [1:0] winner;
	logic is_draw, game_over;
	logic [3:0] time_left;

	connect4_game #(.BLINK_CYCLES(2), .DROP_CYCLES(2), .ONE_SEC_CYCLES(4)) dut (
		clk, reset, left_key, right_key, drop_key, turn_time,
		fb, current_player, cursor_col, winner, is_draw, game_over, time_left
	);

	// Clock set up
	parameter CLOCK_PERIOD = 100;
	initial begin
		clk <= 0;
		forever #(CLOCK_PERIOD / 2) clk <= ~clk;
	end
	
	// Actions to avoid typing so much
	task automatic press_drop();
		drop_key <= 1; @(posedge clk);
		drop_key <= 0; repeat(12) @(posedge clk);
	endtask

	task automatic press_right();
		right_key <= 1; @(posedge clk);
		right_key <= 0; @(posedge clk);
	endtask

	task automatic press_left();
		left_key <= 1; @(posedge clk);
		left_key <= 0; @(posedge clk);
	endtask

	// Tests
	initial begin
		// Test 1: Reset with 5s turn timer
		reset <= 1; left_key <= 0; right_key <= 0; drop_key <= 0; turn_time <= 4'd5; 					@(posedge clk);
		reset <= 0; 																						repeat(2) 	@(posedge clk);

		// Test 2: Timeout automatic drop for P1, now its P2's turn and the timer resets 
		repeat(35) @(posedge clk); 

		// Test 3: P1 goes crazy and hits P2 with vertical win in col 0
		press_right(); press_drop(); 
		press_left();  press_drop(); 
		press_right(); press_drop(); 
		press_left();  press_drop(); 
		press_right(); press_drop(); 
		press_left();  press_drop(); 

		repeat(6) @(posedge clk);
		
		$stop;
	end
endmodule