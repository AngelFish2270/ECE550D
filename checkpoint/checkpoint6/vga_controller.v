module vga_controller(iRST_n,
                      iVGA_CLK,
                      oBLANK_n,
                      oHS,
                      oVS,
                      b_data,
                      g_data,
                      r_data,
                      // Coordinates
                      paddle_l_y,
                      paddle_r_y,
                      ball_x,
                      ball_y,
                      score_p1, // New: P1 Score Input
                      score_p2  // New: P2 Score Input
                      );
                      
input iRST_n;
input iVGA_CLK;
output reg oBLANK_n;
output reg oHS;
output reg oVS;
output [7:0] b_data;
output [7:0] g_data;
output [7:0] r_data;

// Coordinates
input [9:0] paddle_l_y;
input [9:0] paddle_r_y;
input [9:0] ball_x;
input [9:0] ball_y;
input [3:0] score_p1; // 0-9
input [3:0] score_p2; // 0-9

///////// ////                      
reg [18:0] ADDR;
reg [23:0] bgr_data;
wire VGA_CLK_n;
wire [7:0] index;
wire [23:0] bgr_data_raw;
wire cBLANK_n,cHS,cVS,rst;

assign rst = ~iRST_n;

video_sync_generator LTM_ins (.vga_clk(iVGA_CLK),
                              .reset(rst),
                              .blank_n(cBLANK_n),
                              .HS(cHS),
                              .VS(cVS));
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

assign VGA_CLK_n = ~iVGA_CLK;

// pixel coordinates derived from ADDR
reg [9:0] pixel_x; // 0..639
reg [8:0] pixel_y; // 0..479

always @(posedge VGA_CLK_n or negedge iRST_n) begin
    if (!iRST_n) begin
        pixel_x <= 10'd0;
        pixel_y <= 9'd0;
    end else begin
        pixel_y <= ADDR / 640;
        pixel_x <= ADDR - (pixel_y * 640);
    end
end

// ============================================================
// Object Dimensions
// ============================================================
parameter PADDLE_W = 10;
parameter PADDLE_H = 60;
parameter BALL_SIZE = 10;
parameter PADDLE_L_X = 30;
parameter PADDLE_R_X = 600;

// ============================================================
// Draw Logic
// ============================================================

wire in_paddle_l;
assign in_paddle_l = (pixel_x >= PADDLE_L_X) && (pixel_x < PADDLE_L_X + PADDLE_W) &&
                     (pixel_y >= paddle_l_y) && (pixel_y < paddle_l_y + PADDLE_H);

wire in_paddle_r;
assign in_paddle_r = (pixel_x >= PADDLE_R_X) && (pixel_x < PADDLE_R_X + PADDLE_W) &&
                     (pixel_y >= paddle_r_y) && (pixel_y < paddle_r_y + PADDLE_H);

wire in_ball;
assign in_ball = (pixel_x >= ball_x) && (pixel_x < ball_x + BALL_SIZE) &&
                 (pixel_y >= ball_y) && (pixel_y < ball_y + BALL_SIZE);

// -------------------------------------------------------------------
// Digit Drawing Logic (Simple 5x7 pixel font scaled up)
// -------------------------------------------------------------------
// P1 Score Position: x=280, y=20
// P2 Score Position: x=360, y=20
// Digit Size: Width 20px, Height 30px (Each "pixel" scaled 4x)

wire in_score_p1;
wire in_score_p2;

// Calculate current pixel relative to the top-left of the digit
wire [9:0] rel_x_p1 = pixel_x - 280;
wire [9:0] rel_y_p1 = pixel_y - 20;
wire [9:0] rel_x_p2 = pixel_x - 360;
wire [9:0] rel_y_p2 = pixel_y - 20;

// Check if the current pixel is within the drawing region
wire region_p1 = (pixel_x >= 280 && pixel_x < 300 && pixel_y >= 20 && pixel_y < 50);
wire region_p2 = (pixel_x >= 360 && pixel_x < 380 && pixel_y >= 20 && pixel_y < 50);

// Digit Bitmap Definition (5x7 matrix, 1 means lit)
reg [34:0] digit_bitmap; // 7 rows * 5 cols = 35 bits

// Select bitmap based on the digit to display
reg [3:0] current_digit;
always @(*) begin
    if (region_p1) current_digit = score_p1;
    else if (region_p2) current_digit = score_p2;
    else current_digit = 0;

    case(current_digit)
        4'd0: digit_bitmap = 35'b01110100011000110001100011000101110;
        4'd1: digit_bitmap = 35'b00100011000010000100001000010001110;
        4'd2: digit_bitmap = 35'b01110100010000100110010001000011111;
        4'd3: digit_bitmap = 35'b11111000100010001110000010000111110;
        4'd4: digit_bitmap = 35'b00010001100101010010111110001000010;
        4'd5: digit_bitmap = 35'b11111100001000011110000010000111110;
        4'd6: digit_bitmap = 35'b01110100001000011110100011000101110;
        4'd7: digit_bitmap = 35'b11111000010001000100001000010000100;
        4'd8: digit_bitmap = 35'b01110100011000101110100011000101110;
        4'd9: digit_bitmap = 35'b01110100011000101111000010000101110;
        default: digit_bitmap = 35'b0;
    endcase
end

// Check if the specific bit is 1
// We map the 20x30 region to the 5x7 bitmap (Each dot is 4x4 pixels)
wire [2:0] map_x = region_p1 ? (rel_x_p1[4:2]) : (rel_x_p2[4:2]); // div 4
wire [2:0] map_y = region_p1 ? (rel_y_p1[4:2]) : (rel_y_p2[4:2]); // div 4
wire bit_active;

// Bitmap index calculation: row * 5 + col. Note Verilog indexing is reversed.
assign bit_active = (map_x < 5 && map_y < 7) ? digit_bitmap[34 - (map_y * 5 + map_x)] : 1'b0;

assign in_score_p1 = region_p1 && bit_active;
assign in_score_p2 = region_p2 && bit_active;

// ============================================================
// Final Color Selection
// ============================================================
reg [23:0] final_color;

always @(posedge VGA_CLK_n or negedge iRST_n) begin
    if (!iRST_n) begin
        final_color <= 24'h000000;
    end else begin
        // Priority: Score > Ball > Paddle > Background
        if (in_score_p1 || in_score_p2)
            final_color <= 24'hFFFF00; // Yellow Score
        else if (in_ball)
            final_color <= 24'hFF0000; // Red Ball
        else if (in_paddle_l || in_paddle_r)
            final_color <= 24'hFFFFFF; // White Paddle
        else
            final_color <= 24'h000000; // Black Background
    end
end

always @(posedge VGA_CLK_n) bgr_data <= final_color;

assign b_data = bgr_data[23:16];
assign g_data = bgr_data[15:8];
assign r_data = bgr_data[7:0];

always@(negedge iVGA_CLK)
begin
  oHS<=cHS;
  oVS<=cVS;
  oBLANK_n<=cBLANK_n;
end

endmodule