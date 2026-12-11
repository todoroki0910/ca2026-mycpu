// SPDX-License-Identifier: MIT
// quiz-nn: write the routines of Problem E of the quiz here, in RV32I assembly.
// The contracts are in quiz-nn.h; the checks in main.c say what each routine
// must compute, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); a0 and a1 carry the arguments and the results; s0 to s11 and sp
// must come back as they were; a routine may call another one of this file.
// quiz_states (the array of states) is defined by main.c: use
// lui/addi with %hi(quiz_states) and %lo(quiz_states). The tables of the network
// come in through the pointer in a1 of quiz_net.

    .text

# p * 1197 + o, modulo 2^32: 1197 = 9 * 133 = 9 * (128 + 4 + 1).
    .globl quiz_rank
    .type quiz_rank, @function
quiz_rank:                      # a0 = p * 1197 + o, p = a0, o = a1
    # t0 = 9p.
    slli    t0, a0, 3
    add     t0, t0, a0
    # 133 * 9p = (9p << 7) + (9p << 2) + 9p.
    slli    t1, t0, 7
    slli    t2, t0, 2
    add     t1, t1, t2
    add     t0, t0, t1
    add     a0, t0, a1
    ret
    .size quiz_rank, .-quiz_rank

# quiz_states + 130 * i: 130 * i = ((i << 6) + i) << 1.
    .globl quiz_slot
    .type quiz_slot, @function
quiz_slot:                      # a0 = quiz_states + 130 * i, i = a0
    slli    t0, a0, 6
    add     a0, a0, t0
    slli    a0, a0, 1
    lui     t1, %hi(quiz_states)
    addi    t1, t1, %lo(quiz_states)
    add     a0, a0, t1
    ret
    .size quiz_slot, .-quiz_slot

# Element dst = element src: 32 words and one halfword, no byte access.
    .globl quiz_state_copy
    .type quiz_state_copy, @function
quiz_state_copy:                # element dst = element src, dst = a0, src = a1 (even)
    # Nothing to do when the two elements are the same.
    beq     a0, a1, 1f
    lui     t0, %hi(quiz_states)
    addi    t0, t0, %lo(quiz_states)
    # a0 = address of dst, a1 = address of src: base + 130 * i.
    slli    t1, a0, 7
    slli    t2, a0, 1
    add     t1, t1, t2
    add     a0, t0, t1
    slli    t1, a1, 7
    slli    t2, a1, 1
    add     t1, t1, t2
    add     a1, t0, t1
    # Unrolled: load 8 words, then store them, so no store waits on the load
    # just before it in a pipelined core.
    lw      t1, 0(a1)
    lw      t2, 4(a1)
    lw      t3, 8(a1)
    lw      t4, 12(a1)
    lw      t5, 16(a1)
    lw      t6, 20(a1)
    lw      a2, 24(a1)
    lw      a3, 28(a1)
    sw      t1, 0(a0)
    sw      t2, 4(a0)
    sw      t3, 8(a0)
    sw      t4, 12(a0)
    sw      t5, 16(a0)
    sw      t6, 20(a0)
    sw      a2, 24(a0)
    sw      a3, 28(a0)
    lw      t1, 32(a1)
    lw      t2, 36(a1)
    lw      t3, 40(a1)
    lw      t4, 44(a1)
    lw      t5, 48(a1)
    lw      t6, 52(a1)
    lw      a2, 56(a1)
    lw      a3, 60(a1)
    sw      t1, 32(a0)
    sw      t2, 36(a0)
    sw      t3, 40(a0)
    sw      t4, 44(a0)
    sw      t5, 48(a0)
    sw      t6, 52(a0)
    sw      a2, 56(a0)
    sw      a3, 60(a0)
    lw      t1, 64(a1)
    lw      t2, 68(a1)
    lw      t3, 72(a1)
    lw      t4, 76(a1)
    lw      t5, 80(a1)
    lw      t6, 84(a1)
    lw      a2, 88(a1)
    lw      a3, 92(a1)
    sw      t1, 64(a0)
    sw      t2, 68(a0)
    sw      t3, 72(a0)
    sw      t4, 76(a0)
    sw      t5, 80(a0)
    sw      t6, 84(a0)
    sw      a2, 88(a0)
    sw      a3, 92(a0)
    lw      t1, 96(a1)
    lw      t2, 100(a1)
    lw      t3, 104(a1)
    lw      t4, 108(a1)
    lw      t5, 112(a1)
    lw      t6, 116(a1)
    lw      a2, 120(a1)
    lw      a3, 124(a1)
    sw      t1, 96(a0)
    sw      t2, 100(a0)
    sw      t3, 104(a0)
    sw      t4, 108(a0)
    sw      t5, 112(a0)
    sw      t6, 116(a0)
    sw      a2, 120(a0)
    sw      a3, 124(a0)
    lhu     t1, 128(a1)
    sh      t1, 128(a0)
1:
    ret
    .size quiz_state_copy, .-quiz_state_copy

# a * b modulo 2^32, a signed, b from -4096 to 4096.
    .globl quiz_mul16
    .type quiz_mul16, @function
quiz_mul16:                     # a0 = a * b, a = a0, b = a1 from -4096 to 4096
    # Shift and add is exact modulo 2^32 for any multiplicand; only the
    # multiplier must be non-negative: a * b = (-a) * (-b).
    bgez    a1, 1f
    neg     a0, a0
    neg     a1, a1
1:
    # b <= 4096 has at most 13 bits: at most 4 iterations of 4 bits.
    mv      t0, a0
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
    ret
    .size quiz_mul16, .-quiz_mul16

# The sine network, exactly as ref_net: for j = 0..7,
#   z = ((W[j] * u) >> 12) + B[j], act = TAB interpolated at z, acc += V[j] * act,
# with acc starting at B2 * 4096, and the result acc >> 12 (all shifts srai).
# p: W at byte 0, B at 16, V at 32, B2 at 48, TAB at 50.
    .globl quiz_net
    .type quiz_net, @function
quiz_net:                       # a0 = the sine of u in Q4.12, u = a0, tables at a1
    # a0 = u, a1 = p, a5 = acc, a6 = &W[j], a7 = &W[8] (the end),
    # t4 = 16384 and t5 = 32767 for the clamp. The local multiply keeps all of
    # them: it uses only a2, a3, a4, t1, t2 and returns through t6.
    lh      a5, 48(a1)
    slli    a5, a5, 12
    mv      a6, a1
    addi    a7, a1, 16
    lui     t4, 4
    lui     t5, 8
    addi    t5, t5, -1
1:
    # z = ((W[j] * u) >> 12) + B[j]; u >= 0 is the multiplier.
    lh      a2, 0(a6)
    mv      a3, a0
    jal     t6, .Lnmul
    srai    a4, a4, 12
    lh      t0, 16(a6)
    add     t0, a4, t0
    # t = z + 16384, clamped to 0..32767.
    add     t0, t0, t4
    bgez    t0, 7f
    li      t0, 0
7:
    ble     t0, t5, 8f
    mv      t0, t5
8:
    # i = t >> 10, f = t & 1023 (f >= 0 is the multiplier).
    srli    t3, t0, 10
    andi    a3, t0, 1023
    slli    t3, t3, 1
    add     t3, a1, t3
    lh      t0, 50(t3)
    lh      a2, 52(t3)
    # act = TAB[i] + (((TAB[i+1] - TAB[i]) * f) >> 10).
    sub     a2, a2, t0
    jal     t6, .Lnmul
    srai    a4, a4, 10
    add     t0, t0, a4
    # acc += V[j] * act; make the multiplier act non-negative: V * act = (-V) * (-act).
    lh      a2, 32(a6)
    mv      a3, t0
    bgez    a3, 9f
    neg     a3, a3
    neg     a2, a2
9:
    jal     t6, .Lnmul
    add     a5, a5, a4
    addi    a6, a6, 2
    bne     a6, a7, 1b
    srai    a0, a5, 12
    ret

# Local multiply: a4 = a2 * a3 modulo 2^32, a3 >= 0, 4 bits of a3 per iteration.
# Clobbers a2, a3, t1, t2; returns through t6.
.Lnmul:
    li      a4, 0
2:
    andi    t1, a3, 1
    beqz    t1, 3f
    add     a4, a4, a2
3:
    andi    t1, a3, 2
    beqz    t1, 4f
    slli    t2, a2, 1
    add     a4, a4, t2
4:
    andi    t1, a3, 4
    beqz    t1, 5f
    slli    t2, a2, 2
    add     a4, a4, t2
5:
    andi    t1, a3, 8
    beqz    t1, 6f
    slli    t2, a2, 3
    add     a4, a4, t2
6:
    slli    a2, a2, 4
    srli    a3, a3, 4
    bnez    a3, 2b
    jr      t6
    .size quiz_net, .-quiz_net

# quiz_dfs(n, x) = quiz_dfs(n - 1, x) + (x ^ n), quiz_dfs(0, x) = x.
# One call per level; each level keeps ra and its term in its own frame.
    .globl quiz_dfs
    .type quiz_dfs, @function
quiz_dfs:                       # a0 = sum over m = n..0 of (x ^ m), n = a0, x = a1
    beqz    a0, 1f
    addi    sp, sp, -16
    sw      ra, 12(sp)
    # Keep this level's term x ^ n; a1 = x is left unchanged by every level.
    xor     t0, a0, a1
    sw      t0, 8(sp)
    addi    a0, a0, -1
    jal     ra, quiz_dfs
    lw      t0, 8(sp)
    add     a0, a0, t0
    lw      ra, 12(sp)
    addi    sp, sp, 16
    ret
1:
    # Level 0: the sum starts at x ^ 0 = x.
    mv      a0, a1
    ret
    .size quiz_dfs, .-quiz_dfs
