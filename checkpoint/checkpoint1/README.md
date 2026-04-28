# addsub-base

name: Elyn Li
netID: rl369

module alu:
Use module cla to perform addtion and negation.
For addition, simply add two numbers using cla.
For subtraction, add a and the bitwise negation of b (using module reverse), then add 1.
Use ctrl_ALUopcode to control whether to output addition or subtraction.

module cla: 
Perform addition of two data, and determine whether it overflows.
For every bit, S=A^B^C, C[i+1]=A&B+A^B&C.
If c32 is not equal to c31, then an overflow occurs.

module reverse:
Perform bitwise negation.