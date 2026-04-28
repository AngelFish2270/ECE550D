addi $1, $0, 200
addi $2, $0, 320
addi $3, $0, 240
addi $4, $0, 1
addi $5, $0, 1

loop:
lw $6, 3000($0)
addi $7, $0, 29
bne $6, $7, check_s
addi $1, $1, -1
j move_ball

check_s:
addi $7, $0, 27
bne $6, $7, move_ball
addi $1, $1, 1

move_ball:
add $2, $2, $4
add $3, $3, $5

addi $7, $0, 10
blt $3, $7, bounce_y
addi $7, $0, 470
blt $7, $3, bounce_y
j check_x

bounce_y:
sub $5, $0, $5

check_x:
addi $7, $0, 10
blt $2, $7, bounce_x
addi $7, $0, 630
blt $7, $2, bounce_x
j render

bounce_x:
sub $4, $0, $4

render:
sw $1, 2000($0)
sw $1, 2001($0)
sw $2, 2002($0)
sw $3, 2003($0)

addi $6, $0, 20000
delay:
addi $6, $6, -1
bne $6, $0, delay

j loop