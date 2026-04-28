module imem(
    input   [11:0]  address,
    input           clock,
    output reg [31:0]  q
);
    always @(*) begin 
        case (address)
            // === Initialization ===
            12'd0: q = 32'h20010000; // addi $1, $0, 0   (Init P1 Score)
            12'd1: q = 32'h20020000; // addi $2, $0, 0   (Init P2 Score)
            12'd2: q = 32'h200A0100; // addi $10, $0, 256 (Mask for Bit 8: 0x100)
            12'd3: q = 32'h200B0200; // addi $11, $0, 512 (Mask for Bit 9: 0x200)

            // === Main Loop (Addr 4) ===
            12'd4: q = 32'h8C030BB8; // lw $3, 3000($0)  (Read Status from HW)
            
            // Check P1 (Bit 8)
            12'd5: q = 32'h0183A802; // and $6, $3, $10  (Check if Bit 8 is set)
            12'd6: q = 32'h10C00003; // bne $6, $0, 3    (If set, jump to Addr 10: ScoreP1)
            
            // Check P2 (Bit 9)
            12'd7: q = 32'h0183B002; // and $6, $3, $11  (Check if Bit 9 is set)
            12'd8: q = 32'h10C00003; // bne $6, $0, 3    (If set, jump to Addr 12: ScoreP2)
            
            12'd9: q = 32'h08000004; // j 4              (Jump back to Main Loop)

            // === Score P1 (Addr 10) ===
            12'd10: q = 32'h20210001; // addi $1, $1, 1  (P1 Score++)
            12'd11: q = 32'h08000012; // j 18            (Jump to Update Screen)

            // === Score P2 (Addr 12) ===
            12'd12: q = 32'h20420001; // addi $2, $2, 1  (P2 Score++)
            12'd13: q = 32'h08000012; // j 18            (Jump to Update Screen)

            // Padding (14-17 unused)
            12'd14: q = 32'h00000000;
            12'd15: q = 32'h00000000;
            12'd16: q = 32'h00000000;
            12'd17: q = 32'h00000000;

            // === Update Screen (Addr 18) ===
            // Combine scores: P1 in upper 16 bits, P2 in lower 16 bits
            12'd18: q = 32'h00273C04; // sll $7, $1, 16  (Shift P1 to upper 16)
            12'd19: q = 32'h00E23803; // or $7, $7, $2   (Combine with P2)
            12'd20: q = 32'h38E70BB9; // sw $7, 3001($0) (Write to Hex Display Register)

            // === Wait for Signal Release (Addr 21) ===
            // Wait for ball to reset and signal to go low, otherwise we count 1000 points instantly
            12'd21: q = 32'h8C030BB8; // lw $3, 3000($0) (Read Status)
            12'd22: q = 32'h1060FFFF; // bne $3, $0, -1  (If Status != 0, stay here at 21)
            12'd23: q = 32'h08000004; // j 4             (Status is 0, back to Main Loop)

            default: q = 32'h00000000;
        endcase
    end
endmodule