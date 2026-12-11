// SPDX-License-Identifier: MIT
// quiz-enc: write the instruction builders of Problem A of the quiz here, in RV32I
// assembly. The contracts are in quiz-enc.h; the checks in main.c say what each
// routine must return, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); the arguments are in a0, a1, ... and the word comes back in a0; s0 to
// s11 and sp must come back as they were; a routine may call another one of this file.
// Every routine below returns zero, so every check fails until you replace it.

   .text

# I format: imm[11:0] | rs1 | funct3 | rd | opcode.
    .globl quiz_mk_i
    .type quiz_mk_i, @function
quiz_mk_i:
    # Shifting by 20 drops the bits above imm[11:0].
    slli    a4, a4, 20
    slli    a3, a3, 15
    slli    a1, a1, 12
    slli    a2, a2, 7
    or      a0, a0, a4
    or      a0, a0, a3
    or      a0, a0, a1
    or      a0, a0, a2
    ret
    .size quiz_mk_i, .-quiz_mk_i

# S format: imm[11:5] | rs2 | rs1 | funct3 | imm[4:0] | 0x23.
    .globl quiz_mk_s
    .type quiz_mk_s, @function
quiz_mk_s:
    # imm[11:5] -> w[31:25]; the shift left drops the sign extension.
    srli    t0, a3, 5
    slli    t0, t0, 25
    # imm[4:0] -> w[11:7].
    andi    t1, a3, 0x1f
    slli    t1, t1, 7
    slli    a2, a2, 20
    slli    a1, a1, 15
    slli    a0, a0, 12
    or      a0, a0, a1
    or      a0, a0, a2
    or      a0, a0, t0
    or      a0, a0, t1
    ori     a0, a0, 0x23
    ret
    .size quiz_mk_s, .-quiz_mk_s

# B format: off[12] | off[10:5] | rs2 | rs1 | funct3 | off[4:1] | off[11] | 0x63.
    .globl quiz_mk_b
    .type quiz_mk_b, @function
quiz_mk_b:
    # off[10:5] -> w[30:25].
    andi    t0, a3, 0x7e0
    slli    t0, t0, 20
    # off[12] -> w[31].
    srli    t1, a3, 12
    slli    t1, t1, 31
    # off[4:1] -> w[11:8].
    andi    t2, a3, 0x1e
    slli    t2, t2, 7
    # off[11] -> w[7]: a right shift by 4 moves bit 11 to bit 7.
    srli    t3, a3, 4
    andi    t3, t3, 0x80
    slli    a2, a2, 20
    slli    a1, a1, 15
    slli    a0, a0, 12
    or      a0, a0, a1
    or      a0, a0, a2
    or      a0, a0, t0
    or      a0, a0, t1
    or      a0, a0, t2
    or      a0, a0, t3
    ori     a0, a0, 0x63
    ret
    .size quiz_mk_b, .-quiz_mk_b

# J format: off[20] | off[10:1] | off[11] | off[19:12] | rd | 0x6F.
    .globl quiz_mk_j
    .type quiz_mk_j, @function
quiz_mk_j:
    # off[19:12] is already in place in w[19:12].
    lui     t0, 0xff
    and     t0, a1, t0
    # off[10:1] -> w[30:21].
    andi    t1, a1, 0x7fe
    slli    t1, t1, 20
    # off[11] -> w[20].
    slli    t2, a1, 20
    srli    t2, t2, 31
    slli    t2, t2, 20
    # off[20] -> w[31].
    srli    t3, a1, 20
    slli    t3, t3, 31
    slli    a0, a0, 7
    or      a0, a0, t0
    or      a0, a0, t1
    or      a0, a0, t2
    or      a0, a0, t3
    ori     a0, a0, 0x6f
    ret
    .size quiz_mk_j, .-quiz_mk_j

# U format: imm20 | rd | opcode.
    .globl quiz_mk_u
    .type quiz_mk_u, @function
quiz_mk_u:
    slli    a2, a2, 12
    slli    a1, a1, 7
    or      a0, a0, a1
    or      a0, a0, a2
    ret
    .size quiz_mk_u, .-quiz_mk_u