module vga_controller_pong(
    iRST_n,
    iVGA_CLK,
    oBLANK_n,
    oHS,
    oVS,
    b_data,
    g_data,
    r_data,
    // 游戏对象坐标输入（来自CPU通过MMIO）
    paddle1_y,      // 左球拍Y坐标 [8:0] (0-479)
    paddle2_y,      // 右球拍Y坐标 [8:0]
    ball_x,         // 球X坐标 [9:0] (0-639)
    ball_y,         // 球Y坐标 [8:0]
    score1,         // 玩家1分数 [3:0]
    score2          // 玩家2分数 [3:0]
);

input iRST_n;
input iVGA_CLK;
output reg oBLANK_n;
output reg oHS;
output reg oVS;
output [7:0] b_data;
output [7:0] g_data;  
output [7:0] r_data;

// 游戏对象坐标输入
input [8:0] paddle1_y;
input [8:0] paddle2_y;
input [9:0] ball_x;
input [8:0] ball_y;
input [3:0] score1;
input [3:0] score2;

// ==================== VGA基础部分 ====================
reg [18:0] ADDR;
reg [23:0] bgr_data;
wire VGA_CLK_n;
wire [7:0] index;
wire [23:0] bgr_data_raw;
wire cBLANK_n, cHS, cVS, rst;

assign rst = ~iRST_n;
assign VGA_CLK_n = ~iVGA_CLK;

// VGA同步生成器
video_sync_generator LTM_ins (
    .vga_clk(iVGA_CLK),
    .reset(rst),
    .blank_n(cBLANK_n),
    .HS(cHS),
    .VS(cVS)
);

// 地址生成器
always @(posedge iVGA_CLK, negedge iRST_n) begin
    if (!iRST_n)
        ADDR <= 19'd0;
    else if (cHS == 1'b0 && cVS == 1'b0)
        ADDR <= 19'd0;
    else if (cBLANK_n == 1'b1)
        ADDR <= ADDR + 1;
end

// 从ROM读取背景图片
img_data img_data_inst (
    .address(ADDR),
    .clock(VGA_CLK_n),
    .q(index)
);

// 颜色查找表
img_index img_index_inst (
    .address(index),
    .clock(iVGA_CLK),
    .q(bgr_data_raw)
);

// ==================== 像素坐标计算 ====================
reg [9:0] pixel_x; // 0..639
reg [8:0] pixel_y; // 0..479

always @(posedge VGA_CLK_n or negedge iRST_n) begin
    if (!iRST_n) begin
        pixel_x <= 10'd0;
        pixel_y <= 9'd0;
    end else begin
        // y = ADDR / 640, x = ADDR - y*640
        pixel_y <= ADDR / 640;
        pixel_x <= ADDR - (pixel_y * 640);
    end
end

// ==================== 游戏参数 ====================
parameter PADDLE_WIDTH = 10;
parameter PADDLE_HEIGHT = 60;
parameter BALL_SIZE = 8;
parameter SCREEN_WIDTH = 640;
parameter SCREEN_HEIGHT = 480;

// ==================== 碰撞检测信号 ====================
wire in_paddle1;    // 在左球拍内
wire in_paddle2;    // 在右球拍内
wire in_ball;       // 在球内
wire in_center_line;// 在中心线内
wire in_score1_area; // 在玩家1分数显示区
wire in_score2_area; // 在玩家2分数显示区

// 左球拍区域：x=5到15
assign in_paddle1 = (pixel_x >= 5) && 
                    (pixel_x < (5 + PADDLE_WIDTH)) && 
                    (pixel_y >= paddle1_y) && 
                    (pixel_y < (paddle1_y + PADDLE_HEIGHT));

// 右球拍区域：x=SCREEN_WIDTH-15到SCREEN_WIDTH-5
assign in_paddle2 = (pixel_x >= (SCREEN_WIDTH - PADDLE_WIDTH - 5)) && 
                    (pixel_x < (SCREEN_WIDTH - 5)) && 
                    (pixel_y >= paddle2_y) && 
                    (pixel_y < (paddle2_y + PADDLE_HEIGHT));

// 球区域
assign in_ball = (pixel_x >= ball_x) && 
                 (pixel_x < (ball_x + BALL_SIZE)) && 
                 (pixel_y >= ball_y) && 
                 (pixel_y < (ball_y + BALL_SIZE));

// 中心线（虚线）- 屏幕中心
assign in_center_line = (pixel_x == (SCREEN_WIDTH / 2)) && 
                        ((pixel_y % 10) < 5);  // 每10像素画5像素的虚线

// 分数显示区域（简化：用方块表示）
assign in_score1_area = (pixel_x >= 20) && (pixel_x < 60) && 
                        (pixel_y >= 20) && (pixel_y < 40) &&
                        (score1 > 0);  // 分数大于0才显示
                        
assign in_score2_area = (pixel_x >= (SCREEN_WIDTH - 60)) && 
                        (pixel_x < (SCREEN_WIDTH - 20)) && 
                        (pixel_y >= 20) && (pixel_y < 40) &&
                        (score2 > 0);

// ==================== 颜色定义 ====================
localparam [23:0] COLOR_WHITE = 24'hFFFFFF;
localparam [23:0] COLOR_RED   = 24'hFF0000;
localparam [23:0] COLOR_GREEN = 24'h00FF00;
localparam [23:0] COLOR_BLUE  = 24'h0000FF;

reg [23:0] final_color;

// ==================== 颜色选择逻辑 ====================
always @(posedge VGA_CLK_n or negedge iRST_n) begin
    if (!iRST_n) begin
        final_color <= 24'h000000;
    end else begin
        // 优先级：球 > 球拍 > 分数 > 中心线 > 背景
        if (in_ball)
            final_color <= COLOR_RED;           // 红色球
        else if (in_paddle1 || in_paddle2)
            final_color <= COLOR_WHITE;         // 白色球拍
        else if (in_score1_area || in_score2_area)
            final_color <= COLOR_GREEN;         // 绿色分数显示
        else if (in_center_line)
            final_color <= COLOR_WHITE;         // 白色中心线
        else
            final_color <= bgr_data_raw;        // 背景图片
    end
end

// ==================== 输出 ====================
always @(posedge VGA_CLK_n) 
    bgr_data <= final_color;

assign b_data = bgr_data[23:16];
assign g_data = bgr_data[15:8];
assign r_data = bgr_data[7:0];

// 同步信号延迟
always @(negedge iVGA_CLK) begin
    oHS <= cHS;
    oVS <= cVS;
    oBLANK_n <= cBLANK_n;
end

endmodule