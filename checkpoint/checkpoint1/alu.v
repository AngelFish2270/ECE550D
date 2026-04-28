module alu (
	input  [31:0] data_operandA,
	input  [31:0] data_operandB,
	input  [4:0]  ctrl_ALUopcode,
	input  [4:0]  ctrl_shiftamt,
	output [31:0] data_result,
	output        isNotEqual,
	output        isLessThan,
	output        overflow
	);

	// 加法
	wire [31:0] add_result;
	wire        add_cout;
	wire        add_overflow;

	cla add (
		.a       (data_operandA),
		.b       (data_operandB),
		.cin     (1'b0),
		.sum     (add_result),
		.cout    (add_cout),
		.overflow(add_overflow)
	);

	// 减法: A - B = A + (-B)
	wire [31:0] b_reverse;
	wire [31:0] subtract_result;
	wire        subtract_cout;
	wire        subtract_overflow;

	reverse r (data_operandB, b_reverse);

	cla subtract (
		.a       (data_operandA),
		.b       (b_reverse),
		.cin     (1'b1),
		.sum     (subtract_result),
		.cout    (subtract_cout),
		.overflow(subtract_overflow)
	);

	// 选择加减法
	assign data_result = ctrl_ALUopcode[0] ? subtract_result : add_result;
	assign overflow    = ctrl_ALUopcode[0] ? subtract_overflow : add_overflow;

endmodule

// 32位CLA
module cla (
	input  [31:0] a,
	input  [31:0] b,
	input         cin,
	output [31:0] sum,
	output        cout,
	output        overflow
	);

	// g = A & B, p = A ^ B
	wire [31:0] g, p, t;
	wire [32:0] c;

	assign c[0] = cin;

	// 计算每一位
	genvar i;
	generate
		for (i=0; i<32; i=i+1) begin : calculate_sum
			and (g[i], a[i], b[i]);
			xor (p[i], a[i], b[i]);

			xor (sum[i], p[i], c[i]);
			and (t[i], p[i], c[i]);
			or (c[i+1], g[i], t[i]);
		end
	endgenerate

	// 总进位
	assign cout = c[32];

	// 溢出：c32 ≠ c31 则溢出
	xor (overflow, cout, c[31]);

endmodule

// 取反器
module reverse (
	input  [31:0] b,
	output [31:0] b_reverse
);

	genvar i;
	generate
		for (i=0; i<32; i=i+1) begin : calculate_reverse
			not (b_reverse[i], b[i]);
		end
	endgenerate
	
endmodule
