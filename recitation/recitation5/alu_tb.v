`timescale 1 ns / 100 ps

module alu_tb(); // testbenches take no arguments
	reg [31:0] dataA, dataB;
	reg [4:0] ctrl_ALUopcode, ctrl_shiftamt;
	reg clock;
	wire [31:0] data_result;
	wire isNotEqual, isLessThan, overflow;
	 
	alu test_alu (dataA, dataB, ctrl_ALUopcode, ctrl_shiftamt, data_result, isNotEqual, isLessThan, overflow);
    
   // begin simulation
   initial begin
		$display($time, " simulation start");
		clock = 1'b0;
		ctrl_shiftamt = 5'b00001;
		// and
		@(negedge clock);
		ctrl_ALUopcode = 5'b00010;
		dataA = 32'hFFFFFFFF;
		dataB = 32'h00000000;
		@(negedge clock);
		ctrl_ALUopcode = 5'b00010;
		dataA = 32'hFFFF0000;
		dataB = 32'h0000FFFF;
		@(negedge clock);
		ctrl_ALUopcode = 5'b00010;
		dataA = 32'h00001000;
		dataB = 32'h11110100;
		@(negedge clock);
		ctrl_ALUopcode = 5'b00010;
		dataA = 32'h21367823;
		dataB = 32'h91273846;
		@(negedge clock);
		ctrl_ALUopcode = 5'b00010;
		dataA = 32'h65782334;
		dataB = 32'h987ABCDE;
		// or
		@(negedge clock);
		ctrl_ALUopcode = 5'b00011;
		dataA = 32'hEBCD3A12;
		dataB = 32'h34241655;
		@(negedge clock);
		ctrl_ALUopcode = 5'b00011;
		dataA = 32'h13243125;
		dataB = 32'h57856764;
		@(negedge clock);
		ctrl_ALUopcode = 5'b00011;
		dataA = 32'h12343215;
		dataB = 32'h68796787;
		@(negedge clock);
		ctrl_ALUopcode = 5'b00011;
		dataA = 32'hAB586232;
		dataB = 32'hC3242345;
		@(negedge clock);
		ctrl_ALUopcode = 5'b00011;
		dataA = 32'hFFFF1234;
		dataB = 32'h4321FFFF;
		@(negedge clock);
		$stop;
	end
	
   always #10 clock = ~clock;
endmodule
