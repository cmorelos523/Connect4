module win_detector(
	// 1 = P1, 2 = P2
	input logic [3:0][3:0][1:0] board,
	// 0 = none,  1 = P1, 2 = P2
	output logic [1:0] winner,
	// This is used at the end to display the cells belonging to the wining line	
	output logic [3:0][3:0] win_mask,   
	output logic board_full
);

	always_comb begin
		winner = 2'd0;
		win_mask = '0;
		board_full = 1'b1;

		// Check if any cell is still empty
		for (int r = 0; r < 4; r++) begin
			for (int c = 0; c < 4; c++) begin
				if (board[r][c] == 2'd0)
					board_full = 1'b0;
			end
		end

		// Horizontal line check
		for (int r = 0; r < 4; r++) begin
			if (board[r][0] != 2'd0 &&
			    board[r][0] == board[r][1] &&
			    board[r][1] == board[r][2] &&
			    board[r][2] == board[r][3]) begin
				winner = board[r][0];
				win_mask[r] = 4'b1111;
			end
		end

		// Vertical line check
		for (int c = 0; c < 4; c++) begin
			if (board[0][c] != 2'd0 &&
			    board[0][c] == board[1][c] &&
			    board[1][c] == board[2][c] &&
			    board[2][c] == board[3][c]) begin
				winner = board[0][c];
				win_mask[0][c] = 1'b1;
				win_mask[1][c] = 1'b1;
				win_mask[2][c] = 1'b1;
				win_mask[3][c] = 1'b1;
			end
		end

		// Top left to bottom right diagonal
		if (board[0][0] != 2'd0 &&
		    board[0][0] == board[1][1] &&
		    board[1][1] == board[2][2] &&
		    board[2][2] == board[3][3]) begin
			winner = board[0][0];
			win_mask[0][0] = 1'b1;
			win_mask[1][1] = 1'b1;
			win_mask[2][2] = 1'b1;
			win_mask[3][3] = 1'b1;
		end

		// Top right to bottom left diagonal
		if (board[0][3] != 2'd0 &&
		    board[0][3] == board[1][2] &&
		    board[1][2] == board[2][1] &&
		    board[2][1] == board[3][0]) begin
			winner = board[0][3];
			win_mask[0][3] = 1'b1;
			win_mask[1][2] = 1'b1;
			win_mask[2][1] = 1'b1;
			win_mask[3][0] = 1'b1;
		end
	end

endmodule


module win_detector_testbench();
	logic [3:0][3:0][1:0] board;
	logic [1:0] winner;
	logic [3:0][3:0] win_mask;
	logic board_full;

	win_detector dut(board, winner, win_mask, board_full);

	// Tests
	initial begin
		// Test 1: Empty board
		board = '0; #10;

		// Test 2: Mixed row, not a win condition
		board[3][0] = 2'd1; board[3][1] = 2'd2; board[3][2] = 2'd1; board[3][3] = 2'd1; #10;

		// Test 3: P1 horizontal win on bottom row
		board = '0;
		board[3][0] = 2'd1; board[3][1] = 2'd1; board[3][2] = 2'd1; board[3][3] = 2'd1; #10;

		// Test 4: P2 vertical win on column 2
		board = '0;
		board[0][2] = 2'd2; board[1][2] = 2'd2; board[2][2] = 2'd2; board[3][2] = 2'd2; #10;

		// Test 5: P1 diagonal win
		board = '0;
		board[0][0] = 2'd1; board[1][1] = 2'd1; board[2][2] = 2'd1; board[3][3] = 2'd1; #10;

		// Test 6: Full board draw (no 4 in a row)
		board[0] = {2'd1, 2'd2, 2'd1, 2'd2};
		board[1] = {2'd1, 2'd2, 2'd1, 2'd2};
		board[2] = {2'd2, 2'd1, 2'd2, 2'd1};
		board[3] = {2'd2, 2'd1, 2'd2, 2'd1}; #10;

		$stop;
	end
endmodule