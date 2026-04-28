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
	
	// and
	wire [31:0] and_result;
	and_32 and1 (
		.a       (data_operandA),
		.b       (data_operandB),
		.c		   (and_result)
	);
	
	// or
	wire [31:0] or_result;
	or_32 or1 (
		.a       (data_operandA),
		.b       (data_operandB),
		.c		   (or_result)
	);
	
	// sll
	wire [31:0] sll_result;
	sll sll1(
		.a       (data_operandA),
		.shiftamt(ctrl_shiftamt),
		.b		   (sll_result)
	);
	
	// sra
	wire [31:0] sra_result;
	sra sra1(
		.a       (data_operandA),
		.shiftamt(ctrl_shiftamt),
		.b		   (sra_result)
	);
	
	// 选择功能
	wire is_add, is_subtract, is_and, is_or, is_sll, is_sra;
	
	// 加法：00000
	nor (is_add, ctrl_ALUopcode[2], ctrl_ALUopcode[1], ctrl_ALUopcode[0]);
	
	// 减法：00001
	wire is_subtract_temp_1;
	nor (is_subtract_temp_1, ctrl_ALUopcode[2], ctrl_ALUopcode[1]);
	and (is_subtract, is_subtract_temp_1, ctrl_ALUopcode[0]);
	
	// and：00010
	wire is_and_temp_1;
	nor (is_and_temp_1, ctrl_ALUopcode[2], ctrl_ALUopcode[0]);
	and (is_and, is_and_temp_1, ctrl_ALUopcode[1]);
	
	// or：00011
	wire is_or_temp_1;
	not (is_or_temp_1, ctrl_ALUopcode[2]);
	and (is_or, is_or_temp_1, ctrl_ALUopcode[1], ctrl_ALUopcode[0]);

	// sll：00100
	wire is_sll_temp_1;
	nor (is_sll_temp_1, ctrl_ALUopcode[1], ctrl_ALUopcode[0]);
	and (is_sll, is_sll_temp_1, ctrl_ALUopcode[2]);
	
	// sra：00101
	wire is_sra_temp_1;
	not (is_sra_temp_1, ctrl_ALUopcode[1]);
	and (is_sra, is_sra_temp_1, ctrl_ALUopcode[2], ctrl_ALUopcode[0]);
	
	// 根据功能决定结果
	assign data_result = is_add      ? add_result :
								is_subtract ? subtract_result :
								is_and      ? and_result :
								is_or       ? or_result  :
								is_sll      ? sll_result :
								is_sra      ? sra_result : 32'b0;
	
	// 根据功能决定溢出
	assign overflow = is_add ? add_overflow :
							is_subtract ? subtract_overflow : 1'b0;
	
	//	减法：判断等于
	wire not_equal;
	assign not_equal = subtract_result ? 1'b1 : 1'b0;
	and (isNotEqual, is_subtract, not_equal);
	
	// 减法：判断小于
	wire a0b0, a1b1, a0b1, a1b0;
	and (a0b0, ~data_operandA[31], ~data_operandB[31]);
	and (a1b1, data_operandA[31], data_operandB[31]);
	and (a0b1, ~data_operandA[31], data_operandB[31]);
	and (a1b0, data_operandA[31], ~data_operandB[31]);
	wire result_sign;
	assign result_sign = subtract_result[31] ? 1'b1 : 1'b0;
	wire sign_same;
	or (sign_same, a0b0, a1b1);
	wire sign_same_less;
	and (sign_same_less, sign_same, result_sign);
	wire less_than;
	or (less_than, same_sign_less, a1b0);
	and (isLessThan, is_subtract, less_than);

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

// and器
module and_32 (
	input  [31:0] a,b,
	output [31:0] c
);
	genvar i;
	generate
		for (i=0; i<32; i=i+1) begin : calculate_and
			and (c[i], a[i], b[i]);
		end
	endgenerate
endmodule

// or器
module or_32 (
	input  [31:0] a,b,
	output [31:0] c
);
	genvar i;
	generate
		for (i=0; i<32; i=i+1) begin : calculate_and
			or (c[i], a[i], b[i]);
		end
	endgenerate
endmodule

// 左移器
module sll (
	input  [31:0] a,
	input  [4:0]  shiftamt,
	output [31:0] b
);
	wire [31:0] temp [0:4];
    assign temp[0] = shiftamt[0] ? {a[30:0], 1'b0} : a;
    assign temp[1] = shiftamt[1] ? {temp[0][29:0], 2'b0} : temp[0];
    assign temp[2] = shiftamt[2] ? {temp[1][27:0], 4'b0} : temp[1];
    assign temp[3] = shiftamt[3] ? {temp[2][23:0], 8'b0} : temp[2];
    assign temp[4] = shiftamt[4] ? {temp[3][15:0], 16'b0} : temp[3];
    assign b = temp[4];
endmodule

// 右移器
module sra (
    input  [31:0] a,
    input  [4:0]  shiftamt,
    output [31:0] b
);
    wire [31:0] temp [0:4];
    wire sign = a[31];
    assign temp[0] = shiftamt[0] ? {{1{sign}}, a[31:1]} : a;
    assign temp[1] = shiftamt[1] ? {{2{sign}}, temp[0][31:2]} : temp[0];
    assign temp[2] = shiftamt[2] ? {{4{sign}}, temp[1][31:4]} : temp[1];
    assign temp[3] = shiftamt[3] ? {{8{sign}}, temp[2][31:8]} : temp[2];
    assign temp[4] = shiftamt[4] ? {{16{sign}}, temp[3][31:16]} : temp[3];
    assign b = temp[4];
endmodule
