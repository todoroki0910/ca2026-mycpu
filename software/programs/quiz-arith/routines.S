// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.

    .text

# a * b modulo 2^32, unsigned: shift and add over the bits of the smaller operand.
    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:                      # a0 = a * b modulo 2^32, a = a0, b = a1
    # Loop over the smaller operand (a1), which has fewer bits to scan.
    mv      t0, a0
    bgeu    a0, a1, 1f
    mv      t0, a1
    mv      a1, a0
1:
    li      a0, 0
    # Four bits of the multiplier per iteration: the loop test and the two
    # shifts are paid once per 4 bits instead of once per bit.
2:
    andi    t1, a1, 1
    beqz    t1, 3f
    add     a0, a0, t0
3:
    andi    t1, a1, 2
    beqz    t1, 4f
    slli    t2, t0, 1
    add     a0, a0, t2
4:
    andi    t1, a1, 4
    beqz    t1, 5f
    slli    t2, t0, 2
    add     a0, a0, t2
5:
    andi    t1, a1, 8
    beqz    t1, 6f
    slli    t2, t0, 3
    add     a0, a0, t2
6:
    slli    t0, t0, 4
    srli    a1, a1, 4
    bnez    a1, 2b
    ret
    .size quiz_mulu, .-quiz_mulu

# a * b in Q15, rounded to nearest with ties away from zero.
    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:                    # a0 = a * b in Q15, rounded, a tie away from zero
    # Shift and add is exact modulo 2^32 for a negative multiplicand too, and the
    # product (at most 2^30 in size) fits in 32 bits, so only the multiplier has
    # to be non-negative: a * b = (-a) * (-b).
    bgez    a1, 1f
    neg     a0, a0
    neg     a1, a1
1:
    mv      t0, a0
    li      a0, 0
    # Four bits of the multiplier per iteration: the loop test and the two
    # shifts are paid once per 4 bits instead of once per bit.
2:
    andi    t1, a1, 1
    beqz    t1, 3f
    add     a0, a0, t0
3:
    andi    t1, a1, 2
    beqz    t1, 4f
    slli    t2, t0, 1
    add     a0, a0, t2
4:
    andi    t1, a1, 4
    beqz    t1, 5f
    slli    t2, t0, 2
    add     a0, a0, t2
5:
    andi    t1, a1, 8
    beqz    t1, 6f
    slli    t2, t0, 3
    add     a0, a0, t2
6:
    slli    t0, t0, 4
    srli    a1, a1, 4
    bnez    a1, 2b
    # Round to nearest, ties away from zero: add 2^14, minus 1 for a negative
    # product, then shift right arithmetically by 15.
    srli    t1, a0, 31
    lui     t2, 4
    sub     t2, t2, t1
    add     a0, a0, t2
    srai    a0, a0, 15
    ret
    .size quiz_qmul15, .-quiz_qmul15

# n / d in a0 and n % d in a1, unsigned, d != 0.
    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:                   # a0 = n / d, a1 = n % d (unsigned, d != 0)
    # a2 = divisor, a1 = what is left of n (the remainder at the end),
    # a0 = quotient, a3 = the quotient bit of the current divisor position.
    mv      a2, a1
    mv      a1, a0
    li      a0, 0
    bltu    a1, a2, 7f
    li      a3, 1
    # Align the divisor in 5 steps instead of bit by bit: find the largest s
    # with d << s <= n. Testing d <= n >> s is the same and cannot overflow.
    srli    t0, a1, 16
    bltu    t0, a2, 1f
    slli    a2, a2, 16
    slli    a3, a3, 16
1:
    srli    t0, a1, 8
    bltu    t0, a2, 2f
    slli    a2, a2, 8
    slli    a3, a3, 8
2:
    srli    t0, a1, 4
    bltu    t0, a2, 3f
    slli    a2, a2, 4
    slli    a3, a3, 4
3:
    srli    t0, a1, 2
    bltu    t0, a2, 4f
    slli    a2, a2, 2
    slli    a3, a3, 2
4:
    srli    t0, a1, 1
    bltu    t0, a2, 5f
    slli    a2, a2, 1
    slli    a3, a3, 1
5:
    # Subtract the divisor wherever it fits, then move one position right.
    bltu    a1, a2, 6f
    sub     a1, a1, a2
    or      a0, a0, a3
6:
    srli    a3, a3, 1
    srli    a2, a2, 1
    bnez    a3, 5b
7:
    ret
    .size quiz_udivmod, .-quiz_udivmod

# floor(sqrt(x)) in a0 and x - a0 * a0 in a1, x unsigned.
    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:                     # a0 = floor(sqrt(x)), a1 = x - a0 * a0
    # a1 = what is left of x (the remainder at the end), a0 = root, t0 = bit.
    mv      a1, a0
    li      a0, 0
    # Start bit 4^15, 4^11, 4^7 or 4^3, chosen from the top bytes of x. Each is
    # an odd power of 4, so the number of stages down to bit 1 is even.
    lui     t0, 0x40000
    srli    t1, a1, 24
    bnez    t1, 1f
    lui     t0, 0x400
    srli    t1, a1, 16
    bnez    t1, 1f
    lui     t0, 4
    srli    t1, a1, 8
    bnez    t1, 1f
    li      t0, 64
1:
    # Skip two stages at once while both of their bits are above x; this keeps
    # the number of stages even. t0 reaches 0 only when x = 0.
    srli    t1, t0, 2
    bleu    t1, a1, 2f
    srli    t0, t0, 4
    bnez    t0, 1b
    ret
2:
    # Two stages per iteration, so the loop test runs once per two stages.
    # Each stage tries root + bit and keeps it if it fits in what is left of x.
    add     t1, a0, t0
    srli    a0, a0, 1
    bltu    a1, t1, 3f
    sub     a1, a1, t1
    add     a0, a0, t0
3:
    srli    t0, t0, 2
    add     t1, a0, t0
    srli    a0, a0, 1
    bltu    a1, t1, 4f
    sub     a1, a1, t1
    add     a0, a0, t0
4:
    srli    t0, t0, 2
    bnez    t0, 2b
    ret
    .size quiz_isqrt, .-quiz_isqrt

# The smaller of a and b, signed.
    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:                      # a0 = the smaller of a0 and a1 (signed)
    blt     a0, a1, 1f
    mv      a0, a1
1:
    ret
    .size quiz_smin, .-quiz_smin

# The number of leading zero bits of v, v != 0: a 5-step binary search.
    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:                      # a0 = the leading zeros of a0 (a0 != 0)
    # Binary search with branches: each step costs 2 cycles when the top half of
    # what is left has a 1, and 4 when it is all zeros and gets shifted out.
    # a1 counts one more than the zeros shifted out, so the last step is a sub.
    li      a1, 1
    srli    t0, a0, 16
    bnez    t0, 1f
    slli    a0, a0, 16
    li      a1, 17
1:
    srli    t0, a0, 24
    bnez    t0, 2f
    slli    a0, a0, 8
    addi    a1, a1, 8
2:
    srli    t0, a0, 28
    bnez    t0, 3f
    slli    a0, a0, 4
    addi    a1, a1, 4
3:
    srli    t0, a0, 30
    bnez    t0, 4f
    slli    a0, a0, 2
    addi    a1, a1, 2
4:
    # Top bit set: the count is a1 - 1; clear: one more zero, a1.
    srli    t0, a0, 31
    sub     a0, a1, t0
    ret
    .size quiz_clz5, .-quiz_clz5
