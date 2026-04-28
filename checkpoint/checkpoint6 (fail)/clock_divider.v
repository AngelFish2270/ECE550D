module clock_divider(input clock, output reg slow_clock);
    reg [1:0] count;

    initial begin
        count = 0;
        slow_clock = 0;
    end

    always @(posedge clock) begin
        count <= count + 1'b1;
        slow_clock <= count[1]; 
    end
endmodule
