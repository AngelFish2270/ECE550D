module full_adder(A,B,Cin,Sum,Cout);
	input A,B,Cin;
	output Sum,Cout;
	wire w1,w2,w3,w4;
	
	xor(w1,A,B);
	xor(Sum,w1,Cin);
	
	and(w2,A,B);
	xor(w3,A,B);
	and(w4,w3,Cin);
	or(Cout,w2,w4);
endmodule

module RCA(A,B,Cin,Sum,Cout);
	input [3:0] A,B;
	input Cin;
	output [3:0]Sum;
	output Cout;
	wire w1,w2,w3;
	
	full_adder (A[0],B[0],Cin,Sum[0],w1);
	full_adder (A[1],B[1],w1,Sum[1],w2);
	full_adder (A[2],B[2],w2,Sum[2],w3);
	full_adder (A[3],B[3],w3,Sum[3],Cout);
endmodule
	