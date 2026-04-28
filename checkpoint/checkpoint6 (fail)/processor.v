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
    data_readRegB,                  // I: Data from port B of regfile,

    // Keyboard input (for Pong game)
    keyboard_in                     // I: Keyboard input from PS2
    );

    // Control signals
    input clock, reset;

    // Imem
    output [11:0] address_imem;
    input  [31:0] q_imem;

    // Dmem
    output [11:0] address_dmem;
    output [31:0] data;
    output        wren;
    input  [31:0] q_dmem;

    // Regfile
    output        ctrl_writeEnable;
    output [4:0]  ctrl_writeReg, ctrl_readRegA, ctrl_readRegB;
    output [31:0] data_writeReg;
    input  [31:0] data_readRegA, data_readRegB;

    // Keyboard input
    input  [31:0] keyboard_in;

    /* YOUR CODE STARTS HERE */
    
    // ==================== 指令解码 ====================
    wire [4:0] opcode  = q_imem[31:27];
    wire [4:0] rd      = q_imem[26:22];
    wire [4:0] rs      = q_imem[21:17];
    wire [4:0] rt      = q_imem[16:12];
    wire [4:0] shamt   = q_imem[11:7];
    wire [4:0] aluop   = q_imem[6:2];
    wire [31:0] imm    = {{15{q_imem[16]}}, q_imem[16:0]}; // 符号扩展立即数
    wire [26:0] target = {5'b0, q_imem[26:0]};

    // 操作码解码
    // R-type
    wire is_alu  = ~| (opcode ^ 5'b00000);
    // I-type
    wire is_addi = ~| (opcode ^ 5'b00101);
    wire is_sw   = ~| (opcode ^ 5'b00111);
    wire is_lw   = ~| (opcode ^ 5'b01000);
    wire is_bne  = ~| (opcode ^ 5'b00010);
    wire is_blt  = ~| (opcode ^ 5'b00110);
    // JI-type
    wire is_j    = ~| (opcode ^ 5'b00001);
    wire is_jal  = ~| (opcode ^ 5'b00011);
    wire is_bex  = ~| (opcode ^ 5'b10110);
    wire is_setx = ~| (opcode ^ 5'b10101);
    // JII-type
    wire is_jr   = ~| (opcode ^ 5'b00100);

    // ALU操作解码
    wire is_add = is_alu & (~|(aluop ^ 5'b00000));
    wire is_sub = is_alu & (~|(aluop ^ 5'b00001)); 
    wire is_and = is_alu & (~|(aluop ^ 5'b00010));
    wire is_or  = is_alu & (~|(aluop ^ 5'b00011));
    wire is_sll = is_alu & (~|(aluop ^ 5'b00100));
    wire is_sra = is_alu & (~|(aluop ^ 5'b00101));

    // ==================== ALU ====================
    wire [31:0] dataA = data_readRegA;
    wire [31:0] dataB = (is_addi | is_sw | is_lw) ? imm : data_readRegB;
    wire [4:0]  alu_ctrl_opcode = is_alu ? aluop : 5'b00000;
    wire [31:0] alu_result;
    wire        alu_isNotEqual, alu_isLessThan, alu_overflow;
    
    alu alu_inst(
        .data_operandA(dataA),
        .data_operandB(dataB), 
        .ctrl_ALUopcode(alu_ctrl_opcode),
        .ctrl_shiftamt(shamt),
        .data_result(alu_result),
        .isNotEqual(alu_isNotEqual),
        .isLessThan(alu_isLessThan),
        .overflow(alu_overflow)
    );
    
    // 溢出处理
    wire        overflow_control = alu_overflow & (is_add | is_addi | is_sub);
    wire [31:0] overflow_value   = alu_overflow ? 
                                  (is_add ? 32'd1 : is_addi ? 32'd2 : is_sub ? 32'd3 : 32'd0) : 32'd0;

    // ==================== PC控制 ====================
    reg  [11:0] PC;
    wire [31:0] alu_pc_result, alu_pc_imm_result;
    
    // PC+1
    alu pc_adder(
        .data_operandA({20'b0, PC}),   
        .data_operandB(32'd1),         
        .ctrl_ALUopcode(5'b00000),
        .ctrl_shiftamt(5'd0),
        .data_result(alu_pc_result),
        .isNotEqual(),
        .isLessThan(),
        .overflow()
    );
    
    // PC+1+imm（用于分支）
    alu pc_adder_imm(
        .data_operandA(alu_pc_result),   
        .data_operandB(imm),
        .ctrl_ALUopcode(5'b00000),
        .ctrl_shiftamt(5'd0),
        .data_result(alu_pc_imm_result),
        .isNotEqual(),
        .isLessThan(),
        .overflow()
    );
    
    // 下一个PC值
    wire [11:0] PC_next = reset ? 12'b0 :
                (is_bne & alu_isNotEqual) ? alu_pc_imm_result[11:0] :
                (is_blt & alu_isNotEqual & (!alu_isLessThan)) ? alu_pc_imm_result[11:0] :
                (is_j | is_jal) ? target[11:0] :
                (is_bex & (|data_readRegB)) ? target[11:0] :
                is_jr ? data_readRegB[11:0] :
                alu_pc_result[11:0];
    
    always @(posedge clock or posedge reset) begin
        if (reset)
            PC <= 12'b0;
        else
            PC <= PC_next;
    end

    // ==================== 内存映射IO处理 ====================
    // 关键修改：当读取地址3000时，返回键盘输入而不是dmem内容
    wire [31:0] dmem_read_data;
    assign dmem_read_data = (address_dmem == 12'd3000) ? keyboard_in : q_dmem;

    // ==================== 输出信号 ====================
    // Imem
    assign address_imem = PC;
    
    // Dmem
    assign address_dmem = alu_result[11:0];
    assign data = data_readRegB;
    assign wren = is_sw;
    
    // Regfile
    assign ctrl_writeEnable = (overflow_control | is_alu | is_addi | is_lw | is_jal | is_setx) ? 1'b1 : 1'b0;
    assign ctrl_writeReg    = (overflow_control | is_setx) ? 5'd30 :
                              (is_alu | is_addi | is_lw) ? rd :
                              is_jal ? 5'd31 : 5'b0;
    assign ctrl_readRegA    = rs;
    assign ctrl_readRegB    = is_bex ? 5'd30 :
                              is_alu ? rt :
                              rd;
    
    // 关键修改：使用dmem_read_data（包含键盘输入）
    assign data_writeReg    = overflow_control ? overflow_value :
                              is_setx ? target :
                              is_lw ? dmem_read_data :           // 使用处理后的内存数据
                              (is_alu | is_addi) ? alu_result :
                              is_jal ? alu_pc_result :
                              32'b0;

    /* YOUR CODE ENDS HERE */
endmodule