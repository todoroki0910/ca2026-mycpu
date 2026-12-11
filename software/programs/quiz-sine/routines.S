// SPDX-License-Identifier: MIT
// quiz-sine: write the routines of Problem D of the quiz here, in RV32I
// assembly. The contracts are in quiz-sine.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// The harness gives no table: the coefficients A, B and C of quiz_sinq are yours
// to derive and to place (quiz-sine.h says how), and so is Q = 1024.

    .text

# BF16 of a binary32 pattern: round to nearest, ties to even, then keep the top half.
    .globl quiz_f32_to_bf16
    .type quiz_f32_to_bf16, @function
quiz_f32_to_bf16:               # a0 = the BF16 pattern of the binary32 pattern a0 (no NaN)
    # The lowest kept bit (bit 16) breaks the tie toward even.
    srli    t0, a0, 16
    andi    t0, t0, 1
    add     a0, a0, t0
    # Add 0x7FFF; a carry out of the fraction raises the exponent by itself.
    lui     t1, 8
    addi    t1, t1, -1
    add     a0, a0, t1
    srli    a0, a0, 16
    ret
    .size quiz_f32_to_bf16, .-quiz_f32_to_bf16

# Fold an angle into 0..Q (Q = 1024) and the sign of its sine.
    .globl quiz_fold
    .type quiz_fold, @function
quiz_fold:                      # a0 = r (0 to Q), a1 = 1 when the sine of the angle a0 is negative
    # neg = bit 11, the half-turn bit.
    srli    a1, a0, 11
    andi    a1, a1, 1
    # p = angle mod 2Q.
    andi    a0, a0, 0x7ff
    # p <= Q: r = p.
    sltiu   t0, a0, 1025
    bnez    t0, 1f
    # p > Q: r = 2Q - p, which is (-p) mod 2Q for p in 1..2047.
    neg     a0, a0
    andi    a0, a0, 0x7ff
1:
    ret
    .size quiz_fold, .-quiz_fold

# floor(x * y / 2^15), unsigned, x * y < 2^32.
    .globl quiz_mulq15
    .type quiz_mulq15, @function
quiz_mulq15:                    # a0 = (a0 * a1) >> 15, unsigned, the product below 2^32
    # Loop over the smaller operand, 4 bits per iteration.
    mv      t0, a0
    bgeu    a0, a1, 1f
    mv      t0, a1
    mv      a1, a0
1:
    li      a0, 0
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
    srli    a0, a0, 15
    ret
    .size quiz_mulq15, .-quiz_mulq15

# P(x / Q) in Q15 with the quiz's Horner steps. A = 51421, and from
# A - B + C = 2^15 and A - 3B + 5C = 0: C = 2269, B = 20922.
# u = 32x, so u * u = 1024 x^2 and u * t = 32 x t: the products use x (11 bits)
# as the multiplier instead of u (16 bits). The multiplies are fully unrolled,
# one andi/beqz per multiplier bit and no loop counter.
    .globl quiz_sinq
    .type quiz_sinq, @function
quiz_sinq:                      # a0 = P(x / Q) in Q15, x = a0 from 0 to Q
    # u2 = (u * u) >> 15 = (x * x) >> 5.
    andi    t1, a0, 1
    neg     t1, t1
    and     a4, a0, t1
    andi    t1, a0, 2
    beqz    t1, 1f
    slli    t2, a0, 1
    add     a4, a4, t2
1:
    andi    t1, a0, 4
    beqz    t1, 1f
    slli    t2, a0, 2
    add     a4, a4, t2
1:
    andi    t1, a0, 8
    beqz    t1, 1f
    slli    t2, a0, 3
    add     a4, a4, t2
1:
    andi    t1, a0, 16
    beqz    t1, 1f
    slli    t2, a0, 4
    add     a4, a4, t2
1:
    andi    t1, a0, 32
    beqz    t1, 1f
    slli    t2, a0, 5
    add     a4, a4, t2
1:
    andi    t1, a0, 64
    beqz    t1, 1f
    slli    t2, a0, 6
    add     a4, a4, t2
1:
    andi    t1, a0, 128
    beqz    t1, 1f
    slli    t2, a0, 7
    add     a4, a4, t2
1:
    andi    t1, a0, 256
    beqz    t1, 1f
    slli    t2, a0, 8
    add     a4, a4, t2
1:
    andi    t1, a0, 512
    beqz    t1, 1f
    slli    t2, a0, 9
    add     a4, a4, t2
1:
    andi    t1, a0, 1024
    beqz    t1, 1f
    slli    t2, a0, 10
    add     a4, a4, t2
1:
    srli    a1, a4, 5
    # C * u2 with shifts: 2269 = 2^11 + 2^8 - 2^5 - 2^1 - 1.
    slli    t0, a1, 11
    slli    t1, a1, 8
    add     t0, t0, t1
    slli    t1, a1, 5
    sub     t0, t0, t1
    slli    t1, a1, 1
    sub     t0, t0, t1
    sub     t0, t0, a1
    srli    t0, t0, 15
    # t = B - ((C * u2) >> 15), B = 20922 = 5 * 4096 + 442; t < 2^15.
    lui     t3, 5
    addi    t3, t3, 442
    sub     t3, t3, t0
    # t = A - ((u2 * t) >> 15), A = 51421 = 13 * 4096 - 1827; t is the multiplier.
    andi    t1, t3, 1
    neg     t1, t1
    and     a4, a1, t1
    andi    t1, t3, 2
    beqz    t1, 1f
    slli    t2, a1, 1
    add     a4, a4, t2
1:
    andi    t1, t3, 4
    beqz    t1, 1f
    slli    t2, a1, 2
    add     a4, a4, t2
1:
    andi    t1, t3, 8
    beqz    t1, 1f
    slli    t2, a1, 3
    add     a4, a4, t2
1:
    andi    t1, t3, 16
    beqz    t1, 1f
    slli    t2, a1, 4
    add     a4, a4, t2
1:
    andi    t1, t3, 32
    beqz    t1, 1f
    slli    t2, a1, 5
    add     a4, a4, t2
1:
    andi    t1, t3, 64
    beqz    t1, 1f
    slli    t2, a1, 6
    add     a4, a4, t2
1:
    andi    t1, t3, 128
    beqz    t1, 1f
    slli    t2, a1, 7
    add     a4, a4, t2
1:
    andi    t1, t3, 256
    beqz    t1, 1f
    slli    t2, a1, 8
    add     a4, a4, t2
1:
    andi    t1, t3, 512
    beqz    t1, 1f
    slli    t2, a1, 9
    add     a4, a4, t2
1:
    andi    t1, t3, 1024
    beqz    t1, 1f
    slli    t2, a1, 10
    add     a4, a4, t2
1:
    srli    t4, t3, 11
    andi    t1, t4, 1
    beqz    t1, 1f
    slli    t2, a1, 11
    add     a4, a4, t2
1:
    andi    t1, t4, 2
    beqz    t1, 1f
    slli    t2, a1, 12
    add     a4, a4, t2
1:
    andi    t1, t4, 4
    beqz    t1, 1f
    slli    t2, a1, 13
    add     a4, a4, t2
1:
    andi    t1, t4, 8
    beqz    t1, 1f
    slli    t2, a1, 14
    add     a4, a4, t2
1:
    srli    a4, a4, 15
    lui     t3, 13
    addi    t3, t3, -1827
    sub     t3, t3, a4
    # p = (u * t) >> 15 = (x * t) >> 10.
    andi    t1, a0, 1
    neg     t1, t1
    and     a4, t3, t1
    andi    t1, a0, 2
    beqz    t1, 1f
    slli    t2, t3, 1
    add     a4, a4, t2
1:
    andi    t1, a0, 4
    beqz    t1, 1f
    slli    t2, t3, 2
    add     a4, a4, t2
1:
    andi    t1, a0, 8
    beqz    t1, 1f
    slli    t2, t3, 3
    add     a4, a4, t2
1:
    andi    t1, a0, 16
    beqz    t1, 1f
    slli    t2, t3, 4
    add     a4, a4, t2
1:
    andi    t1, a0, 32
    beqz    t1, 1f
    slli    t2, t3, 5
    add     a4, a4, t2
1:
    andi    t1, a0, 64
    beqz    t1, 1f
    slli    t2, t3, 6
    add     a4, a4, t2
1:
    andi    t1, a0, 128
    beqz    t1, 1f
    slli    t2, t3, 7
    add     a4, a4, t2
1:
    andi    t1, a0, 256
    beqz    t1, 1f
    slli    t2, t3, 8
    add     a4, a4, t2
1:
    andi    t1, a0, 512
    beqz    t1, 1f
    slli    t2, t3, 9
    add     a4, a4, t2
1:
    andi    t1, a0, 1024
    beqz    t1, 1f
    slli    t2, t3, 10
    add     a4, a4, t2
1:
    srli    a0, a4, 10
    ret
    .size quiz_sinq, .-quiz_sinq
