# Acknowledgement: I collaborated with Kingsley on this project

.data
stack:  .space  100
ostack: .space  100
expr:   .asciiz "1+2*3-4/2+10"

.text
.globl  main

main:
    la      $t0,    expr            # pointer to expression
    la      $t1,    stack           # pointer to numeric stack
    la      $t2,    ostack          # pointer to operator stack
    addi    $t1,    $t1,    100     # starts at top of stack
    addi    $t2,    $t2,    100
    add     $t7,    $t2,    $zero   # pointer to top of operator stack
    addi    $t5,    $zero,  0       # initialize number accumulator to 0
    li      $s6,    48

sparse_loop:
    lb      $t3,   0($t0)
    beqz    $t3,   end_parse        # exit if null terminator
    li      $t4,   10               # for number extraction
    
    # Check if character is digit
    slti    $t6,   $t3,   48       # < '0'?
    bnez    $t6,   operator_tracker
    slti    $t6,   $t3,   58       # <= '9'?
    beqz    $t6,   operator_tracker
    
    # Extract number
    mul     $t5,   $t5,   $t4
    addi    $t3,   $t3,   -48      # convert ASCII to digit
    add     $t5,   $t5,   $t3
    addi    $t0,   $t0,   1        # next character
    j       sparse_loop

operator_tracker:
    # Push number to stack
    addi    $t1,   $t1,   -4
    sw      $t5,   0($t1)
    li      $t5,   0               # reset accumulator
    
    # Store current operator
    move    $s3,   $t3
    
    # Save return address
    addi    $sp,   $sp,   -4
    sw      $ra,   0($sp)
    
    # Compare operator precedence

compareLoop:
    beq     $t7,   $t2,   push_current_op  # if stack empty
    
    lb      $t8,   0($t7)         # get top operator
    jal     get_top_precedence
    move    $s0,   $v0
    
    move    $a0,   $s3
    jal     get_current_precedence
    move    $s1,   $v0
    
    blt     $s0,   $s1,   push_current_op
    
    # Process top operator
    jal     top_operator
    j       compareLoop
    
push_current_op:
    # Push current operator
    addi    $t7,   $t7,   -1
    sb      $s3,   0($t7)
    
    # Restore return address
    lw      $ra,   0($sp)
    addi    $sp,   $sp,   4
    
    addi    $t0,   $t0,   1       # next character
    j       sparse_loop

top_operator:
    # Pop operator
    lb      $t8,   0($t7)
    addi    $t7,   $t7,   1
    
    # Pop operands (right first)
    lw      $a0,   0($t1)
    addi    $t1,   $t1,   4
    lw      $a1,   0($t1)
    addi    $t1,   $t1,   4
    
    # Perform operation
    beq     $t8,   42,    multiplication
    beq     $t8,   43,    addition
    beq     $t8,   45,    subtraction
    beq     $t8,   47,    division
    
multiplication:
    mul     $s1,   $a1,   $a0
    j       results
addition:
    add     $s1,   $a1,   $a0
    j       results
subtraction:
    sub     $s1,   $a1,   $a0
    j       results
division:
    div     $a1,   $a0
    mflo    $s1

results:
    # Push result
    addi    $t1,   $t1,   -4
    sw      $s1,   0($t1)
    jr      $ra

end_parse:
    # Push last number if exists
    beqz    $t5,   final_calculations
    addi    $t1,   $t1,   -4
    sw      $t5,   0($t1)

final_calculations:
    beq     $t7,   $t2,   finish
    
    # Pop operator
    lb      $t8,   0($t7)
    addi    $t7,   $t7,   1
    
    # Pop operands
    lw      $a0,   0($t1)
    addi    $t1,   $t1,   4
    lw      $a1,   0($t1)
    addi    $t1,   $t1,   4
    
    # Perform operation
    beq     $t8,   42,    multiply
    beq     $t8,   43,    plus
    beq     $t8,   45,    subtract
    beq     $t8,   47,    divis
    
multiply:
    mul     $s1,   $a1,   $a0
    j       push_result
plus:
    add     $s1,   $a1,   $a0
    j       push_result
subtract:
    sub     $s1,   $a1,   $a0
    j       push_result
divis:
    div     $a1,   $a0
    mflo    $s1

push_result:
    addi    $t1,   $t1,   -4
    sw      $s1,   0($t1)
    j       final_calculations

finish:
    add     $v1,     $v1,      $s1
    lw      $a0,   0($t1)      # get final result
    li      $v0,   10          # exit
    syscall

get_top_precedence:
    lb      $t9,   0($t7)
    li      $v0,   0
    beq     $t9,   43,    top_pre1   # addition
    beq     $t9,   45,    top_pre1   # subtraction
    beq     $t9,   42,    top_pre2   # multiplication
    beq     $t9,   47,    top_pre2   # division
    jr      $ra
top_pre1:
    li      $v0,   1
    jr      $ra
top_pre2:
    li      $v0,   2
    jr      $ra

get_current_precedence:
    li      $v0,   0
    beq     $a0,   43,    current_1  # addition
    beq     $a0,   45,    current_1  # subtraction
    beq     $a0,   42,    current_2  # multiplication
    beq     $a0,   47,    current_2  # division
    jr      $ra
current_1:
    li      $v0,   1
    jr      $ra
current_2:
    li      $v0,   2
    jr      $ra