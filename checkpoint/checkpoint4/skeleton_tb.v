`timescale 1ns / 1ps

module skeleton_tb;

    reg clock, reset;

    wire imem_clock, dmem_clock, processor_clock, regfile_clock;

    skeleton uut (
        .clock(clock),
        .reset(reset),
        .imem_clock(imem_clock),
        .dmem_clock(dmem_clock),
        .processor_clock(processor_clock),
        .regfile_clock(regfile_clock)
    );

    initial begin
        clock = 0;
        forever #10 clock = ~clock;
    end

    initial begin
        reset = 1;
        #40;           
        reset = 0;
    end

    initial begin
        //test 1000ns
        #2000;
        $display("\n==== Simulation finished ====\n");
        $stop;
    end

    always @(negedge clock) begin
		$display("Time=%t | r1=%0d r2=%0d r3=%0d r4=%0d r5=%0d r6=%0d r7=%0d r8=%0d r9=%0d r10=%0d r11=%0d r12=%0d r13=%0d",
			  $time,
			  uut.my_regfile.registers[1],
			  uut.my_regfile.registers[2],
			  uut.my_regfile.registers[3],
			  uut.my_regfile.registers[4],
			  uut.my_regfile.registers[5],
			  uut.my_regfile.registers[6],
			  uut.my_regfile.registers[7],
			  uut.my_regfile.registers[8],
			  uut.my_regfile.registers[9],
			  uut.my_regfile.registers[10],
			  uut.my_regfile.registers[11],
			  uut.my_regfile.registers[12],
			  uut.my_regfile.registers[13]);
    end


endmodule
