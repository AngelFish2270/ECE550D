module vga_controller(iRST_n,
                      iVGA_CLK,
                      oBLANK_n,
                      oHS,
                      oVS,
                      b_data,
                      g_data,
                      r_data,
							 btn_up,
							 btn_down,
							 btn_left,
							 btn_right);

	
input iRST_n;
input iVGA_CLK;
output reg oBLANK_n;
output reg oHS;
output reg oVS;
output [7:0] b_data;
output [7:0] g_data;  
output [7:0] r_data;

input btn_up;
input btn_down;
input btn_left;
input btn_right;                        
///////// ////                     
reg [18:0] ADDR;
reg [23:0] bgr_data;
wire VGA_CLK_n;
wire [7:0] index;
wire [23:0] bgr_data_raw;
wire cBLANK_n,cHS,cVS,rst;
////
assign rst = ~iRST_n;
video_sync_generator LTM_ins (.vga_clk(iVGA_CLK),
                              .reset(rst),
                              .blank_n(cBLANK_n),
                              .HS(cHS),
                              .VS(cVS));
////
////Addresss generator
always@(posedge iVGA_CLK,negedge iRST_n)
begin
  if (!iRST_n)
     ADDR<=19'd0;
  else if (cHS==1'b0 && cVS==1'b0)
     ADDR<=19'd0;
  else if (cBLANK_n==1'b1)
     ADDR<=ADDR+1;
end
//////////////////////////
//////INDEX addr.
assign VGA_CLK_n = ~iVGA_CLK;
img_data	img_data_inst (
	.address ( ADDR ),
	.clock ( VGA_CLK_n ),
	.q ( index )
	);
	
/////////////////////////
//////Add switch-input logic here
	
//////Color table output
img_index	img_index_inst (
	.address ( index ),
	.clock ( iVGA_CLK ),
	.q ( bgr_data_raw)
	);	
//////
// pixel coordinates derived from ADDR
reg [9:0] pixel_x; // 0..639
reg [8:0] pixel_y; // 0..479

always @(posedge VGA_CLK_n or negedge iRST_n) begin
    if (!iRST_n) begin
        pixel_x <= 10'd0;
        pixel_y <= 9'd0;
    end else begin
        // integer division by constant is supported in synthesis for constants
        // compute y = ADDR / 640, x = ADDR - y*640
        pixel_y <= ADDR / 640;
        pixel_x <= ADDR - (pixel_y * 640);
    end
end

parameter SQUARE_W = 16;
parameter SQUARE_H = 16;
parameter MOVE_PERIOD = 24'd2_000_000; // 2e6 ticks of VGA_CLK_n domain

reg [9:0] square_x;
reg [8:0] square_y;
reg [23:0] move_cnt;

// initialize positions on reset
always @(posedge VGA_CLK_n or negedge iRST_n) begin
    if (!iRST_n) begin
        square_x <= 10'd300;
        square_y <= 9'd200;
        move_cnt <= 24'd0;
    end else begin
        if (move_cnt >= MOVE_PERIOD) begin
            move_cnt <= 24'd0;
            if (btn_up && (square_y > 0))
                square_y <= square_y - 1;
            if (btn_down && (square_y < (480 - SQUARE_H)))
                square_y <= square_y + 1;
            if (btn_left && (square_x > 0))
                square_x <= square_x - 1;
            if (btn_right && (square_x < (640 - SQUARE_W)))
                square_x <= square_x + 1;
        end else begin
            move_cnt <= move_cnt + 1;
        end
    end
end

wire in_square;
assign in_square = (pixel_x >= square_x) && (pixel_x < (square_x + SQUARE_W)) &&
                   (pixel_y >= square_y) && (pixel_y < (square_y + SQUARE_H));


localparam [23:0] SQUARE_COLOR = 24'h00FF00; 

reg [23:0] final_color;
always @(posedge VGA_CLK_n or negedge iRST_n) begin
    if (!iRST_n) begin
        final_color <= 24'h000000;
    end else begin
        if (in_square)
            final_color <= SQUARE_COLOR;
        else
            final_color <= bgr_data_raw;
    end
end

always @(posedge VGA_CLK_n) bgr_data <= final_color;

assign b_data = bgr_data[23:16];
assign g_data = bgr_data[15:8];
assign r_data = bgr_data[7:0];

///////////////////
// Delay outputs to match sync timing
// Delay the iHD, iVD,iDEN for one clock cycle;
always@(negedge iVGA_CLK)
begin
  oHS<=cHS;
  oVS<=cVS;
  oBLANK_n<=cBLANK_n;
end

endmodule
 	















