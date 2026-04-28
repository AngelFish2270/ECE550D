module processor(
    // Control signals
    clock,                          // I: The master clock
    reset,                          // I: A reset signal

    // Imem
    address_imem,                   // O: The address of the data to get from imem
    q_imem,                         // I: The data from imem

    // Dmem
    address_dmem,                   // O: The address of the data to get or put from/to dmem
    data,                           // O: The data to write to dmem
    wren,                           // O: Write enable for dmem
    q_dmem,                         // I: The data from dmem

    // Regfile
    ctrl_writeEnable,               // O: Write enable for regfile
    ctrl_writeReg,                  // O: Register to write to in regfile
    ctrl_readRegA,                  // O: Register to read from port A of regfile
    ctrl_readRegB,                  // O: Register to read from port B of regfile
    data_writeReg,                  // O: Data to write to for regfile
    data_readRegA,                  // I: Data from port A of regfile
    data_readRegB                   // I: Data from port B of regfile
);
    // Control signals
    input clock, reset;

    // Imem
    output [11:0] address_imem;
    input [31:0] q_imem;

    // Dmem
    output [11:0] address_dmem;
    output [31:0] data;
    output wren;
    input [31:0] q_dmem;

    // Regfile
    output ctrl_writeEnable;
    output [4:0] ctrl_writeReg, ctrl_readRegA, ctrl_readRegB;
    output [31:0] data_writeReg;
    input [31:0] data_readRegA, data_readRegB;



    /* YOUR CODE STARTS HERE */
		// instruction split
		wire [4:0] opcode = q_imem[31:27];
		wire [4:0] rd     = q_imem[26:22];
		wire [4:0] rs     = q_imem[21:17];
		wire [4:0] rt     = q_imem[16:12];
		wire [4:0] shamt  = q_imem[11:7];
		wire [4:0] aluop  = q_imem[6:2];
		wire [31:0] imm    = {{15{q_imem[16]}}, q_imem[16:0]}; // 17 + 15 = 32

		// opcode
		wire is_alu  = ~| (opcode ^ 5'b00000);
		wire is_addi = ~| (opcode ^ 5'b00101);
		wire is_sw   = ~| (opcode ^ 5'b00111);
		wire is_lw   = ~| (opcode ^ 5'b01000);

		// aluop
		wire is_add = is_alu & (~|(aluop ^ 5'b00000));
		wire is_sub = is_alu & (~|(aluop ^ 5'b00001)); 
		wire is_and = is_alu & (~|(aluop ^ 5'b00010));
		wire is_or  = is_alu & (~|(aluop ^ 5'b00011));
		wire is_sll = is_alu & (~|(aluop ^ 5'b00100));
		wire is_sra = is_alu & (~|(aluop ^ 5'b00101));

		// alu instance
		wire [31:0] dataA = data_readRegA;
		wire [31:0] dataB = is_alu ? data_readRegB : imm;
		wire [4:0] alu_ctrl_opcode = is_alu ? aluop : 5'b00000;
		wire [31:0] alu_result;
		wire alu_isNotEqual, alu_isLessThan, alu_overflow;
		alu alu_inst(dataA, dataB, alu_ctrl_opcode, shamt,alu_result, alu_isNotEqual, alu_isLessThan, alu_overflow);
		// overflow
		wire overflow_control = alu_overflow & (is_add | is_addi | is_sub);
		wire [31:0] overflow_value = alu_overflow ? (is_add  ? 32'd1 : is_addi ? 32'd2 : is_sub  ? 32'd3 : 32'd0) : 32'd0;

		// PC
		reg [11:0] PC;
		wire [31:0] alu_pc_result;
		wire alu_pc_overflow, alu_pc_isNotEq, alu_pc_isLess;
		alu pc_adder({20'b0, PC}, 32'd1, 5'b00000, 5'd0, alu_pc_result, alu_pc_isNotEq, alu_pc_isLess, alu_pc_overflow);
		wire [11:0] PC_next;
		assign PC_next = reset ? 12'b0 : alu_pc_result[11:0];
		always @(posedge clock or posedge reset) begin
			 PC = PC_next;
		end

		// output
		// Imem
		assign address_imem = PC;
		// Dmem
		assign address_dmem = alu_result[11:0];
		assign data = data_readRegB;
		assign wren = is_sw;
		// Regfile
		assign ctrl_writeEnable = (overflow_control | is_alu | is_addi | is_lw) ? 1'b1 : 1'b0;
		assign ctrl_writeReg = overflow_control ? 5'd30 : (is_alu | is_addi | is_lw) ? rd : 5'b00000;
		assign ctrl_readRegA = rs;
		assign ctrl_readRegB = is_sw ? rd : rt;
		assign data_writeReg = overflow_control ? overflow_value : is_lw ? q_dmem : (is_alu | is_addi) ? alu_result : 32'b0;

    /* YOUR CODE ENDS HERE */
endmodule