# Regfile

## Personal Information
**name:** Elyn Li
**netID:** rl369

## Module discription
**module regfile**
Use dffe to build 32 32-bit registers.
Use decoder to decode the ctrl signals.
Combine the writing ctrl and enable signal to decide which register should be written.
Use tristate buffer to read data controlled by ctrl signals.

**module dffe_ref** 
Basic storage unit.
When clk rises and enable is 1, write the data.
When clr is 1, set the data to zero.
The port q outputs the data. 

**module decoder**
5-bit to 32-bit decoder.
Convert the input write and read signals into signals corresponding to 32 registers.