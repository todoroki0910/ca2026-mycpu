// SPDX-License-Identifier: MIT
// quiz-enc: write the instruction builders of Problem A of the quiz here, in RV32I
// assembly. The contracts are in quiz-enc.h; the checks in main.c say what each
// routine must return, and `make -C <task> quiz` prints what it costs.
//
// Rules: base RV32I only (no M, no CSR, no ecall: scripts/quiz-check.py reads this
// object file); the arguments are in a0, a1, ... and the word comes back in a0; s0 to
// s11 and sp must come back as they were; a routine may call another one of this file.

    .text

# I format: imm[11:0] | rs1 | funct3 | rd | opcode.
    .globl quiz_mk_i
    .type quiz_mk_i, @function
quiz_mk_i:                      # a0 = opcode, a1 = funct3, a2 = rd, a3 = rs1, a4 = imm (12 bits)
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
quiz_mk_s:                      # a0 = funct3, a1 = rs1, a2 = rs2, a3 = imm (-2048 to 2047)
    # Horner from the top field down. andi keeps imm[11:5] at bits 11:5; the bits
    # above are pushed out of the word by the later shifts (20 in total).
    andi    t0, a3, -32
    or      t0, t0, a2
    slli    t0, t0, 5
    or      t0, t0, a1
    slli    t0, t0, 3
    or      t0, t0, a0
    slli    t0, t0, 5
    # imm[4:0] goes into the 5 free bits, then everything moves up past the opcode.
    andi    t1, a3, 0x1f
    or      t0, t0, t1
    slli    t0, t0, 7
    ori     a0, t0, 0x23
    ret
    .size quiz_mk_s, .-quiz_mk_s

# B format: off[12] | off[10:5] | rs2 | rs1 | funct3 | off[4:1] | off[11] | 0x63.
    .globl quiz_mk_b
    .type quiz_mk_b, @function
quiz_mk_b:                      # a0 = funct3, a1 = rs1, a2 = rs2, a3 = off (even, -4096 to 4094)
    # Horner for off[10:5] | rs2 | rs1 | funct3: off[10:5] already sits at bits
    # 10:5 with bits 4:0 free for rs2, so it needs no shift of its own.
    andi    t0, a3, 0x7e0
    or      t0, t0, a2
    slli    t0, t0, 5
    or      t0, t0, a1
    slli    t0, t0, 3
    or      t0, t0, a0
    slli    t0, t0, 12
    # off[12] -> w[31].
    srli    t1, a3, 12
    slli    t1, t1, 31
    # off[4:1] -> w[11:8].
    andi    t2, a3, 0x1e
    slli    t2, t2, 7
    # off[11] -> w[7]: a right shift by 4 moves bit 11 to bit 7.
    srli    t3, a3, 4
    andi    t3, t3, 0x80
    or      a0, t0, t1
    or      a0, a0, t2
    or      a0, a0, t3
    ori     a0, a0, 0x63
    ret
    .size quiz_mk_b, .-quiz_mk_b

# J format: off[20] | off[10:1] | off[11] | off[19:12] | rd | 0x6F.
    .globl quiz_mk_j
    .type quiz_mk_j, @function
quiz_mk_j:                      # a0 = rd, a1 = off (even, -1048576 to 1048574)
    # One mask moves two fields: off[19:12] is already at w[19:12], and off[20] is
    # the sign of the offset, so bit 31 of off is off[20] and is already at w[31].
    lui     t0, 0x800ff
    and     t0, a1, t0
    # off[10:1] at bits 10:1 and off[11] at bit 0; one shift by 20 then puts them
    # at w[30:21] and w[20].
    andi    t1, a1, 0x7fe
    srli    t2, a1, 11
    andi    t2, t2, 1
    or      t1, t1, t2
    slli    t1, t1, 20
    slli    a0, a0, 7
    or      a0, a0, t0
    or      a0, a0, t1
    ori     a0, a0, 0x6f
    ret
    .size quiz_mk_j, .-quiz_mk_j

# U format: imm20 | rd | opcode.
    .globl quiz_mk_u
    .type quiz_mk_u, @function
quiz_mk_u:                      # a0 = opcode (lui 0x37, auipc 0x17), a1 = rd, a2 = imm20
    slli    a2, a2, 12
    slli    a1, a1, 7
    or      a0, a0, a1
    or      a0, a0, a2
    ret
    .size quiz_mk_u, .-quiz_mk_u
