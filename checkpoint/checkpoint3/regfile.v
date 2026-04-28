module regfile (clock, ctrl_writeEnable, ctrl_reset, ctrl_writeReg, ctrl_readRegA, ctrl_readRegB, data_writeReg, data_readRegA, data_readRegB);
   input clock, ctrl_writeEnable, ctrl_reset;
   input [4:0] ctrl_writeReg, ctrl_readRegA, ctrl_readRegB;
   input [31:0] data_writeReg;
   output [31:0] data_readRegA, data_readRegB;

	// 5位解码到32位
	wire [31:0] write_decode, readA_decode, readB_decode;
	decoder write (ctrl_writeReg, write_decode);
	decoder readA (ctrl_readRegA, readA_decode);
	decoder readB (ctrl_readRegB, readB_decode);
	
	// 输入选择
	wire [31:0] write_enable;
	genvar i;
	generate
		for (i=0; i<32; i=i+1) begin : gen_write_enable
			assign write_enable[i] = write_decode[i] & ctrl_writeEnable;
		end
	endgenerate
	
	// 32个32位寄存器
	wire [31:0] register [0:31];
	// assign register[0] = 32'b0;
	genvar j, k;
   generate
		for (j=0; j<32; j=j+1) begin : gen_register
			for (k=0; k<32; k=k+1) begin : gen_32bit
				dffe_ref bit(.q(register[j][k]), .d(data_writeReg[k]), .clk(clock), .en(write_enable[j]), .clr(ctrl_reset));
			end
		end
   endgenerate
	
	// 输出三态缓冲
	genvar m, n;
	generate
		for (m=0; m<32; m=m+1) begin : gen_tristate_buffer
			for (n=0; n<32; n=n+1) begin : gen_output
				assign data_readRegA[n] = readA_decode[m] ? register[m][n] : 1'bz;
				assign data_readRegB[n] = readB_decode[m] ? register[m][n] : 1'bz;
			end
		end
	endgenerate
endmodule

// 解码器
module decoder (in, out);
	input [4:0] in;
	output [31:0] out;
	
	assign out[0] = ~in[4] & ~in[3] & ~in[2] & ~in[1] & ~in[0];
	assign out[1] = ~in[4] & ~in[3] & ~in[2] & ~in[1] & in[0];
	assign out[2] = ~in[4] & ~in[3] & ~in[2] & in[1] & ~in[0];
	assign out[3] = ~in[4] & ~in[3] & ~in[2] & in[1] & in[0];
	assign out[4] = ~in[4] & ~in[3] & in[2] & ~in[1] & ~in[0];
	assign out[5] = ~in[4] & ~in[3] & in[2] & ~in[1] & in[0];
	assign out[6] = ~in[4] & ~in[3] & in[2] & in[1] & ~in[0];
	assign out[7] = ~in[4] & ~in[3] & in[2] & in[1] & in[0];
	assign out[8] = ~in[4] & in[3] & ~in[2] & ~in[1] & ~in[0];
	assign out[9] = ~in[4] & in[3] & ~in[2] & ~in[1] & in[0];
	assign out[10] = ~in[4] & in[3] & ~in[2] & in[1] & ~in[0];
	assign out[11] = ~in[4] & in[3] & ~in[2] & in[1] & in[0];
	assign out[12] = ~in[4] & in[3] & in[2] & ~in[1] & ~in[0];
	assign out[13] = ~in[4] & in[3] & in[2] & ~in[1] & in[0];
	assign out[14] = ~in[4] & in[3] & in[2] & in[1] & ~in[0];
	assign out[15] = ~in[4] & in[3] & in[2] & in[1] & in[0];
	assign out[16] = in[4] & ~in[3] & ~in[2] & ~in[1] & ~in[0];
	assign out[17] = in[4] & ~in[3] & ~in[2] & ~in[1] & in[0];
	assign out[18] = in[4] & ~in[3] & ~in[2] & in[1] & ~in[0];
	assign out[19] = in[4] & ~in[3] & ~in[2] & in[1] & in[0];
	assign out[20] = in[4] & ~in[3] & in[2] & ~in[1] & ~in[0];
	assign out[21] = in[4] & ~in[3] & in[2] & ~in[1] & in[0];
	assign out[22] = in[4] & ~in[3] & in[2] & in[1] & ~in[0];
	assign out[23] = in[4] & ~in[3] & in[2] & in[1] & in[0];
	assign out[24] = in[4] & in[3] & ~in[2] & ~in[1] & ~in[0];
	assign out[25] = in[4] & in[3] & ~in[2] & ~in[1] & in[0];
	assign out[26] = in[4] & in[3] & ~in[2] & in[1] & ~in[0];
	assign out[27] = in[4] & in[3] & ~in[2] & in[1] & in[0];
	assign out[28] = in[4] & in[3] & in[2] & ~in[1] & ~in[0];
	assign out[29] = in[4] & in[3] & in[2] & ~in[1] & in[0];
	assign out[30] = in[4] & in[3] & in[2] & in[1] & ~in[0];
	assign out[31] = in[4] & in[3] & in[2] & in[1] & in[0];
endmodule