// SPDX-License-Identifier: MIT
// T4 Q3: a loop that reads minstret and uses the value at once, N iterations.

#include <stdint.h>
#include <stdio.h>

#define N 100

int main(void)
{
    uint32_t first, last;

    __asm__ volatile(
        ".option push\n.option arch, +zicsr\n"
        "mv   t3, %[n]\n"
        "li   s1, 0\n"
        "csrr %[f], minstret\n"
        "1:\n"
        "addi t3, t3, -1\n"
        // Serializing: waits for every older instruction to commit
        "csrr a0, minstret\n"
        // Reads the CSR result
        "add  s1, s1, a0\n"
        "bnez t3, 1b\n"
        "mv   %[l], a0\n"
        ".option pop\n"
        : [f] "=&r"(first), [l] "=&r"(last)
        : [n] "r"(N)
        : "t3", "s1", "a0", "memory");

    // The first read in the loop is 2 after `first` (that csrr and addi); then
    // 4 per iteration
    printf("t4q3: minstret per iteration %u\n",
           (unsigned) ((last - first - 2) / (N - 1)));
    return 0;
}
