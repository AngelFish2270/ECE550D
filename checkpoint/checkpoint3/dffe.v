module dffe_ref(q, d, clk, en, clr);
   input d, clk, en, clr; //Inputs
   wire clr; //Internal wire
   output q; //Output
   reg q; //Register
	
	//Intialize q to 0
   initial begin
       q = 1'b0;
   end

   //Set value of q on positive edge of the clock or clear
   always @(posedge clk or posedge clr) begin
       if (clr) q <= 1'b0; //If clear is high, set q to 0
       else if (en) q <= d; //If enable is high, set q to the value of d
	end
endmodule