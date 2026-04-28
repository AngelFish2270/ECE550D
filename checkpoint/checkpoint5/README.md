# README

## Personal Information
**Name:** Elyn Li  
**netID:** rl369  

## Module Description

### skeleton
- Top-level module that connects the processor to memory (imem, dmem) and the register file (regfile).
- Provides clock division and distribution to ensure each module uses the appropriate clock signal.
- Serves as a testing framework for functional verification of the processor.

### processor
The core processor module containing the following main submodules:

#### Instruction Decode Unit
- Parses 32-bit instructions, extracting fields: opcode, destination register (rd), source registers (rs, rt), shift amount (shamt), ALU opcode (aluop)
- Supports sign extension, extending 17-bit immediate values to 32-bit
- Identifies various instruction types: R-type (ALU operations), I-type (immediate, memory access, branch), JI-type (jump), JII-type (register jump)

#### Arithmetic Logic Unit (ALU)
- Executes arithmetic and logic operations: addition, subtraction, AND, OR, logical shift left, arithmetic shift right
- Supports immediate value operations and register-to-register operations
- Outputs operation results, comparison flags (not equal, less than), overflow flag
- Handles overflow exceptions, assigning specific overflow codes for different instruction types

#### Program Counter Unit
- Maintains 12-bit program counter (PC)
- Calculates next instruction address: PC + 1 (default), PC + immediate (branch), target address (jump)
- Supports conditional branches: BNE (branch if not equal), BLT (branch if less than)
- Supports multiple jump methods: J (direct jump), JAL (jump and link), JR (register jump), BEX (conditional jump)

#### Control Signal Generation Unit
- Generates register file control signals based on instruction type:
  - Write enable (ctrl_writeEnable)
  - Write register selection (ctrl_writeReg)
  - Read register selection (ctrl_readRegA, ctrl_readRegB)
- Generates data memory control signals:
  - Write enable (wren)
  - Address and data signals
- Handles special register operations: $30 (overflow register), $31 (link register)

#### Data Path Unit
- Manages internal data flow within the processor
- Selects ALU operands: register values or immediate values
- Determines write-back data sources: ALU results, memory read data, PC value (link), immediate values (setx)
- Handles data forwarding and hazard control

### regfile
- Uses dffe to build 32 32-bit registers.
- Uses a decoder to interpret control signals.
- Combines write control and enable signals to determine which register to write.
- Uses tri-state buffers for controlled data reading.

### dffe_ref
- Basic storage unit.
- Writes data on the rising clock edge when enable is 1.
- Clears data to zero when the clear signal is 1.
- Outputs data via the q port.

### decoder
- 5-bit to 32-bit decoder.
- Converts input write and read signals into control signals corresponding to the 32 registers.