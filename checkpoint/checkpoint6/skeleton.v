module skeleton(resetn, 
	ps2_clock, ps2_data, 										
	debug_data_in, debug_addr, leds, 						
	lcd_data, lcd_rw, lcd_en, lcd_rs, lcd_on, lcd_blon,
	seg1, seg2, seg3, seg4, seg5, seg6, seg7, seg8,		
	VGA_CLK, 														
	VGA_HS,															
	VGA_VS,															
	VGA_BLANK,														
	VGA_SYNC,														
	VGA_R, 														
	VGA_G,	 														
	VGA_B,															
	CLOCK_50,
	KEY);
		
	////////////////////////	VGA	////////////////////////////
	output			VGA_CLK; 				
	output			VGA_HS;					
	output			VGA_VS;					
	output			VGA_BLANK;				
	output			VGA_SYNC;				
	output	[7:0]	VGA_R; 				
	output	[7:0]	VGA_G;	 				
	output	[7:0]	VGA_B; 				
	input			CLOCK_50;

	////////////////////////	PS2	////////////////////////////
	input 			resetn;
	inout 			ps2_data, ps2_clock;
	
	////////////////////////	LCD and Seven Segment	////////////////////////////
	output 			 	lcd_rw, lcd_en, lcd_rs, lcd_on, lcd_blon;
	output 	[7:0] 	leds, lcd_data;
	output 	[6:0] 	seg1, seg2, seg3, seg4, seg5, seg6, seg7, seg8;
	output 	[31:0] 	debug_data_in;
	output 	[11:0] 	debug_addr;
	
	input 	[3:0] 	 KEY;
	
	// ===================================================================
	// 1. Internal Signal Definitions
	// ===================================================================
	wire			 clock;
	wire	[7:0]	 ps2_key_data;
	wire			 ps2_key_pressed;
	wire	[7:0]	 ps2_out;
	
	wire [11:0] address_imem, address_dmem;
	wire [31:0] q_imem, q_dmem, data_dmem;
	wire 		 wren_dmem;
	wire 		 ctrl_writeEnable;
	wire [4:0] 	 ctrl_writeReg, ctrl_readRegA, ctrl_readRegB;
	wire [31:0] data_writeReg, data_readRegA, data_readRegB;

	// Game Coordinates
	reg [9:0] paddle_l_y; 
	reg [9:0] paddle_r_y; 
	reg [9:0] ball_x; 	 	
	reg [9:0] ball_y;
	
    // Velocity Registers
    reg signed [9:0] ball_dx;
    reg signed [9:0] ball_dy;

    // Score Registers (Hardware Controlled)
    reg [3:0] score_p1; // Player 1 Score (Left)
    reg [3:0] score_p2; // Player 2 Score (Right)

    parameter PADDLE_H = 60;
    parameter PADDLE_W = 10;
    parameter PADDLE_L_X = 30;  
    parameter PADDLE_R_X = 600; 
    parameter BALL_SIZE = 10;

    // CLOCK DIVIDER
    reg [25:0] clk_divider;
    always @(posedge CLOCK_50) begin
        clk_divider <= clk_divider + 1;
    end
    
    wire game_tick = clk_divider[19];
    assign clock = clk_divider[14]; 
	
	assign debug_data_in = data_dmem;
	assign debug_addr 	 = address_dmem;
	
	// ===================================================================
	// 2. Module Instantiation
	// ===================================================================

	processor myprocessor(
		.clock(clock), 
		.reset(~resetn), 	
		.address_imem(address_imem), 	
		.q_imem(q_imem),
		.address_dmem(address_dmem), 	
		.data(data_dmem), 	
		.wren(wren_dmem), 	
		.q_dmem(q_dmem),
		.ctrl_writeEnable(ctrl_writeEnable), 	
		.ctrl_writeReg(ctrl_writeReg), 	
		.ctrl_readRegA(ctrl_readRegA), 	
		.ctrl_readRegB(ctrl_readRegB), 	
		.data_writeReg(data_writeReg), 	
		.data_readRegA(data_readRegA), 	
		.data_readRegB(data_readRegB),
		.keyboard_in({24'b0, ps2_out}) 	
	);

	imem my_imem(.address(address_imem), .clock(clock), .q(q_imem));
	dmem my_dmem(.address(address_dmem), .clock(~clock), .data(data_dmem), .wren(wren_dmem), .q(q_dmem));
	regfile my_regfile(.clock(~clock), .ctrl_writeEnable(ctrl_writeEnable), .ctrl_reset(~resetn), 
        .ctrl_writeReg(ctrl_writeReg), .ctrl_readRegA(ctrl_readRegA), .ctrl_readRegB(ctrl_readRegB), 
        .data_writeReg(data_writeReg), .data_readRegA(data_readRegA), .data_readRegB(data_readRegB));
        
	PS2_Interface myps2(CLOCK_50, resetn, ps2_clock, ps2_data, ps2_key_data, ps2_key_pressed, ps2_out);
	
	lcd mylcd(CLOCK_50, ~resetn, 1'b1, ps2_out, lcd_data, lcd_rw, lcd_en, lcd_rs, lcd_on, lcd_blon);

    // Hex displays not needed, set all to 0
	Hexadecimal_To_Seven_Segment hex1(4'b0, seg1);
	Hexadecimal_To_Seven_Segment hex2(4'b0, seg2);
	Hexadecimal_To_Seven_Segment hex3(4'b0, seg3);
	Hexadecimal_To_Seven_Segment hex4(4'b0, seg4);
	Hexadecimal_To_Seven_Segment hex5(4'b0, seg5);
	Hexadecimal_To_Seven_Segment hex6(4'b0, seg6);
	Hexadecimal_To_Seven_Segment hex7(4'b0, seg7);
	Hexadecimal_To_Seven_Segment hex8(4'b0, seg8);
	
	assign leds = ps2_out;

	// ===================================================================
	// 3. KEYBOARD HANDLER
	// ===================================================================
    reg key_w, key_s, key_up, key_down;
    reg ps2_break_code; 

    always @(posedge CLOCK_50 or negedge resetn) begin
        if (~resetn) begin
            key_w <= 0; key_s <= 0;
            key_up <= 0; key_down <= 0;
            ps2_break_code <= 0;
        end else if (ps2_key_pressed) begin
            if (ps2_key_data == 8'hF0) begin
                ps2_break_code <= 1'b1;
            end else if (ps2_key_data == 8'hE0) begin
            end else begin
                if (ps2_break_code) begin
                    if (ps2_key_data == 8'h1D) key_w <= 0;
                    if (ps2_key_data == 8'h1B) key_s <= 0;
                    if (ps2_key_data == 8'h75) key_up <= 0;
                    if (ps2_key_data == 8'h72) key_down <= 0;
                    ps2_break_code <= 0; 
                end else begin
                    if (ps2_key_data == 8'h1D) key_w <= 1;
                    if (ps2_key_data == 8'h1B) key_s <= 1;
                    if (ps2_key_data == 8'h75) key_up <= 1;
                    if (ps2_key_data == 8'h72) key_down <= 1;
                end
            end
        end
    end

	// ===================================================================
	// 4. GAME LOGIC & PHYSICS
	// ===================================================================
	always @(posedge game_tick or negedge resetn) begin
		if (~resetn) begin
			paddle_l_y <= 10'd200;
			paddle_r_y <= 10'd200;
			ball_x 	 	<= 10'd320;
			ball_y 	 	<= 10'd240;
            ball_dx     <= 10'd2; 
			ball_dy     <= 10'd2;
            score_p1    <= 4'd0;
            score_p2    <= 4'd0;
		end else begin
            // Movement Logic
            if (key_w && paddle_l_y > 10) paddle_l_y <= paddle_l_y - 3;
            if (key_s && paddle_l_y < 420) paddle_l_y <= paddle_l_y + 3;
            if (key_up && paddle_r_y > 10) paddle_r_y <= paddle_r_y - 3;
            if (key_down && paddle_r_y < 420) paddle_r_y <= paddle_r_y + 3;

            ball_x <= ball_x + ball_dx;
			ball_y <= ball_y + ball_dy;

            // Wall Bounce (Top/Bottom)
            if (ball_y <= 10) ball_dy <= 10'd2; 
            else if (ball_y >= 470) ball_dy <= -10'd2;

            // Paddle Bounce
            if (ball_dx < 0 && ball_x <= PADDLE_L_X + PADDLE_W && ball_x >= PADDLE_L_X && 
                (ball_y + BALL_SIZE >= paddle_l_y) && (ball_y <= paddle_l_y + PADDLE_H)) 
                ball_dx <= 10'd2; 

            if (ball_dx > 0 && ball_x + BALL_SIZE >= PADDLE_R_X && ball_x <= PADDLE_R_X + PADDLE_W &&
                (ball_y + BALL_SIZE >= paddle_r_y) && (ball_y <= paddle_r_y + PADDLE_H)) 
                ball_dx <= -10'd2; 

            // Score Logic
            if (ball_x <= 2) begin
                if (score_p2 < 9) score_p2 <= score_p2 + 1;
                else score_p2 <= 0; 
                ball_x <= 10'd320;
                ball_y <= 10'd240;
                ball_dx <= -ball_dx; 
            end 
            else if (ball_x >= 635) begin
                if (score_p1 < 9) score_p1 <= score_p1 + 1;
                else score_p1 <= 0;
                ball_x <= 10'd320;
                ball_y <= 10'd240;
                ball_dx <= -ball_dx; 
            end 
		end
	end

	// VGA Controller
	Reset_Delay			r0	(.iCLK(CLOCK_50),.oRESET(DLY_RST)	);
	VGA_Audio_PLL 		p1	(.areset(~DLY_RST),.inclk0(CLOCK_50),.c0(VGA_CTRL_CLK),.c1(AUD_CTRL_CLK),.c2(VGA_CLK)	);
	
	// [Critical Change] Added score_p1 and score_p2 ports
	vga_controller vga_ins(
		.iRST_n(DLY_RST),
		.iVGA_CLK(VGA_CLK),
		.oBLANK_n(VGA_BLANK),
		.oHS(VGA_HS),
		.oVS(VGA_VS),
		.b_data(VGA_B),
		.g_data(VGA_G),
		.r_data(VGA_R),
		.paddle_l_y(paddle_l_y),
		.paddle_r_y(paddle_r_y),
		.ball_x(ball_x),
		.ball_y(ball_y),
		.score_p1(score_p1), // Connect P1 Score
		.score_p2(score_p2)  // Connect P2 Score
	);
	
endmodule