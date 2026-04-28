# addsub-base

# ALU Program

## Personal Information
**name:** Elyn Li
**netID:** rl369

## Module discription
**module alu**
Use module cla to perform addtion and negation.
For addition, simply add two numbers using cla.
For subtraction, add a and the bitwise negation of b (using module reverse), then add 1.
Use and_32 to perform bitewise and.
Use or_32 to perform bitewise or.
Use sll to perform left shift.
Use sra to perform right shift.
Use ctrl_ALUopcode to control which action to perform, and determine the output.

**module cla** 
Perform addition of two data, and determine whether it overflows.
For every bit, S=A^B^C, C[i+1]=A&B+A^B&C.
If c32 is not equal to c31, then an overflow occurs.

**module reverse**
Perform bitwise negation.

**module and_32**
Perform bitwise and.

**module or_32**
Perform bitwise or.

**module sll**
Use character concatenation to perform left shift.
Perform left shift according to each bit of shiftamt in turn.

**module sra**
Use a wire to store the symbol and fill high bits.
Use character concatenation to perform right shift.
Perform left shift according to each bit of shiftamt in turn.