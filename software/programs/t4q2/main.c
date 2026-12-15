// SPDX-License-Identifier: MIT
// T4 Q2: a load whose result is used at distance 3 (two instructions between),
// in a loop of N iterations.

#include <stdint.h>
#include <stdio.h>

#define N 100

static volatile uint32_t word = 7;

int main(void)
{
    uint32_t sum;

    __asm__ volatile(
        "mv   t2, %[p]\n"
        "li   t1, 5\n"
        "mv   t3, %[n]\n"
        "1:\n"
        // Decrement first: the branch reads t3 five instructions later
        "addi t3, t3, -1\n"
        "lw   a1, 0(t2)\n"
        "nop\n"
        "nop\n"
        // Uses the load at distance 3
        "add  s0, a1, t1\n"
        "bnez t3, 1b\n"
        "mv   %[s], s0\n"
        : [s] "=r"(sum)
        : [p] "r"(&word), [n] "r"(N)
        : "t1", "t2", "t3", "a1", "s0", "memory");

    printf("t4q2: %u\n", (unsigned) sum);
    // word + 5
    return sum == 12 ? 0 : 1;
}
