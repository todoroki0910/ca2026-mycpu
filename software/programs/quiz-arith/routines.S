// SPDX-License-Identifier: MIT
// quiz-arith: write the routines of Problem C of the quiz here, in RV32I
// assembly. The contracts are in quiz-arith.h; the checks in main.c say what each
// routine must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// Every routine below returns zeros, so every check fails until you replace it.

    .text

# a * b modulo 2^32, unsigned: shift and add over the bits of the smaller operand.
    .globl quiz_mulu
    .type quiz_mulu, @function
quiz_mulu:
    # Loop over the smaller operand (a1), which has fewer bits to scan.
    mv      t0, a0
    bgeu    a0, a1, 1f
    mv      t0, a1
    mv      a1, a0
1:
    li      a0, 0
2:
    # Add the multiplicand when the low bit of the multiplier is set.
    andi    t1, a1, 1
    beqz    t1, 3f
    add     a0, a0, t0
3:
    slli    t0, t0, 1
    srli    a1, a1, 1
    bnez    a1, 2b
    ret
    .size quiz_mulu, .-quiz_mulu

# a * b in Q15, rounded to nearest with ties away from zero.
    .globl quiz_qmul15
    .type quiz_qmul15, @function
quiz_qmul15:
    # The sign of the result is the sign of a ^ b.
    xor     t2, a0, a1
    # Replace a and b with their magnitudes.
    srai    t0, a0, 31
    xor     a0, a0, t0
    sub     a0, a0, t0
    srai    t0, a1, 31
    xor     a1, a1, t0
    sub     a1, a1, t0
    # Loop over the smaller magnitude.
    bgeu    a0, a1, 1f
    mv      t0, a0
    mv      a0, a1
    mv      a1, t0
1:
    li      t1, 0
2:
    andi    t0, a1, 1
    beqz    t0, 3f
    add     t1, t1, a0
3:
    slli    a0, a0, 1
    srli    a1, a1, 1
    bnez    a1, 2b
    # Round the magnitude: add half of 2^15, then drop 15 bits.
    lui     t0, 4
    add     t1, t1, t0
    srli    t1, t1, 15
    # Apply the sign: negate when the mask is all ones.
    srai    t2, t2, 31
    xor     t1, t1, t2
    sub     a0, t1, t2
    ret
    .size quiz_qmul15, .-quiz_qmul15

# n / d in a0 and n % d in a1, unsigned, d != 0.
    .globl quiz_udivmod
    .type quiz_udivmod, @function
quiz_udivmod:
    # a2 = divisor, a1 = what is left of n (the remainder at the end),
    # a0 = quotient, a3 = the quotient bit of the current divisor position.
    mv      a2, a1
    mv      a1, a0
    li      a0, 0
    li      a3, 1
    bgeu    a2, a1, 2f
1:
    # Shift the divisor left until it reaches n or its top bit is set.
    bltz    a2, 2f
    slli    a2, a2, 1
    slli    a3, a3, 1
    bgtu    a1, a2, 1b
2:
    # Subtract the divisor wherever it fits, then move one position right.
    bltu    a1, a2, 3f
    sub     a1, a1, a2
    or      a0, a0, a3
3:
    srli    a3, a3, 1
    srli    a2, a2, 1
    bnez    a3, 2b
    ret
    .size quiz_udivmod, .-quiz_udivmod

# floor(sqrt(x)) in a0 and x - a0 * a0 in a1, x unsigned.
    .globl quiz_isqrt
    .type quiz_isqrt, @function
quiz_isqrt:
    # a1 = what is left of x (the remainder at the end), a0 = root, t0 = bit.
    mv      a1, a0
    li      a0, 0
    # Start at bit 30, or at bit 14 when x < 2^16.
    lui     t0, 0x40000
    srli    t1, a1, 16
    bnez    t1, 1f
    lui     t0, 4
1:
    # Move the bit down to the highest power of 4 that is <= x.
    bleu    t0, a1, 2f
    srli    t0, t0, 2
    bnez    t0, 1b
    ret
2:
    # Try root + bit; keep it if it fits in what is left of x.
    add     t1, a0, t0
    srli    a0, a0, 1
    bltu    a1, t1, 3f
    sub     a1, a1, t1
    add     a0, a0, t0
3:
    srli    t0, t0, 2
    bnez    t0, 2b
    ret
    .size quiz_isqrt, .-quiz_isqrt

# The smaller of a and b, signed.
    .globl quiz_smin
    .type quiz_smin, @function
quiz_smin:
    blt     a0, a1, 1f
    mv      a0, a1
1:
    ret
    .size quiz_smin, .-quiz_smin

# The number of leading zero bits of v, v != 0: a 5-step binary search.
    .globl quiz_clz5
    .type quiz_clz5, @function
quiz_clz5:
    # Step 16: if the top 16 bits are 0, count 16 and shift them out.
    srli    t0, a0, 16
    seqz    t0, t0
    slli    a1, t0, 4
    sll     a0, a0, a1
    # Step 8.
    srli    t0, a0, 24
    seqz    t0, t0
    slli    t0, t0, 3
    sll     a0, a0, t0
    add     a1, a1, t0
    # Step 4.
    srli    t0, a0, 28
    seqz    t0, t0
    slli    t0, t0, 2
    sll     a0, a0, t0
    add     a1, a1, t0
    # Step 2.
    srli    t0, a0, 30
    seqz    t0, t0
    slli    t0, t0, 1
    sll     a0, a0, t0
    add     a1, a1, t0
    # Step 1: the top bit decides the last count.
    srli    t0, a0, 31
    seqz    t0, t0
    add     a0, a1, t0
    ret
    .size quiz_clz5, .-quiz_clz5