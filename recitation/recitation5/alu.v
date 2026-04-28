module alu(data_operandA, data_operandB, ctrl_ALUopcode, ctrl_shiftamt, data_result, isNotEqual, isLessThan, overflow);
   input wire signed [31:0] data_operandA, data_operandB;
   input wire [4:0] ctrl_ALUopcode, ctrl_shiftamt;
   output reg signed [31:0] data_result;
   output reg isNotEqual, isLessThan, overflow;
	
//	reg [31:0] data_result_t;
//	reg isNotEqual_t, isLessThan_t, overflow_t;
	
//	assign data_result = data_result_t;
//	assign isNotEqual = isNotEqual_t;
//	assign isLessThan = isLessThan_t;
//	assign overflow = overflow_t;
	
	always @(*) begin
		data_result = 32'b0;
		isNotEqual = 1'b0;
		isLessThan = 1'b0;
		overflow = 1'b0;
		case(ctrl_ALUopcode)	
			5'b00000: begin // add
				data_result = data_operandA + data_operandB;
				if (data_operandA > 0 && data_operandB > 0 && data_result < 0) overflow = 1'b1;
				if (data_operandA < 0 && data_operandB < 0 && data_result > 0) overflow = 1'b1;
			end
			5'b00001: begin // subtract
				data_result = data_operandA - data_operandB;
				if (data_operandA > 0 && data_operandB < 0 && data_result < 0) overflow = 1'b1;
				if (data_operandA < 0 && data_operandB > 0 && data_result > 0) overflow = 1'b1;
				isNotEqual = data_result != 0 ? 1'b1 : 1'b0;
				isLessThan = data_operandA < data_operandB ? 1'b1 : 1'b0;
			end
			5'b00010: data_result = data_operandA & data_operandB; // and
			5'b00011: data_result = data_operandA | data_operandB; // or
			5'b00100: data_result = data_operandA << ctrl_shiftamt; // sll
			5'b00101: data_result = data_operandA >>> ctrl_shiftamt; // sra
		endcase
	end
endmodule
