// SPDX-License-Identifier: MIT
// T3 Q3: measure a short division loop with the performance counters, the
// same way perf.c does. Event n is counted by mhpmcounter<n + 2>. All counters
// are frozen, zeroed, released for the kernel and frozen again.
//
// LATE_STOP 0: freeze, then read mcycle (as perf.c does).
// LATE_STOP 1: the freezing csrw is moved one instruction later, past the
//              csrr of mcycle.

#include <mmio.h>
#include <stdint.h>
#include <stdio.h>

// Set to 1 for the second run
#define LATE_STOP 0

// Assemble the CSR instructions with Zicsr enabled locally
#define ZICSR_ON ".option push\n.option arch, +zicsr\n"
#define ZICSR_OFF "\n.option pop"

#define CSRR(csr)                                                         \
    ({                                                                    \
        uint32_t v_;                                                      \
        __asm__ volatile(ZICSR_ON "csrr %0, " #csr ZICSR_OFF : "=r"(v_)); \
        v_;                                                               \
    })
#define CSRW(csr, v) \
    __asm__ volatile(ZICSR_ON "csrw " #csr ", %0" ZICSR_OFF : : "r"(v))

// CY, IR, HPM3..HPM10
#define INHIBIT_ALL 0x7fdu

static const char *const names[8] = {
    "divider busy", "taken branch or jump", "trap taken",  "load-use stall",
    "flush bubble", "I-side wait",          "D-side wait", "other",
};

// Loop count; volatile so the compiler cannot fold the loop into a constant
static volatile uint32_t loop_n = 8;

// The measured kernel: one loop, one division per iteration
static __attribute__((noinline)) uint32_t kernel(uint32_t n)
{
    uint32_t acc = 0;

    for (uint32_t i = 1; i <= n; i++)
        acc += 1000u / i;
    return acc;
}

int main(void)
{
    uint32_t c[10];
    // Read the loop count before the counters run
    uint32_t n = loop_n;

    // Freeze all counters, select the eight events, zero everything
    CSRW(mcountinhibit, INHIBIT_ALL);
    CSRW(mhpmevent3, HPM_EVENT_DIVIDER_BUSY);
    CSRW(mhpmevent4, HPM_EVENT_TAKEN_BRANCH);
    CSRW(mhpmevent5, HPM_EVENT_TRAP_TAKEN);
    CSRW(mhpmevent6, HPM_EVENT_LOAD_USE_STALL);
    CSRW(mhpmevent7, HPM_EVENT_FLUSH_BUBBLE);
    CSRW(mhpmevent8, HPM_EVENT_INSTRUCTION_WAIT);
    CSRW(mhpmevent9, HPM_EVENT_DATA_WAIT);
    CSRW(mhpmevent10, HPM_EVENT_OTHER);
    CSRW(mcycle, 0);
    CSRW(minstret, 0);
    CSRW(mhpmcounter3, 0);
    CSRW(mhpmcounter4, 0);
    CSRW(mhpmcounter5, 0);
    CSRW(mhpmcounter6, 0);
    CSRW(mhpmcounter7, 0);
    CSRW(mhpmcounter8, 0);
    CSRW(mhpmcounter9, 0);
    CSRW(mhpmcounter10, 0);

    // Release: counting starts with the next instruction
    CSRW(mcountinhibit, 0);

    uint32_t result = kernel(n);

#if LATE_STOP
    // Read mcycle first, then freeze: the freeze is one instruction later
    __asm__ volatile(ZICSR_ON
                     "csrr %0, mcycle\n csrw mcountinhibit, %1" ZICSR_OFF
                     : "=&r"(c[0])
                     : "r"(INHIBIT_ALL));
#else
    // Freeze first, then read mcycle
    __asm__ volatile(ZICSR_ON
                     "csrw mcountinhibit, %1\n csrr %0, mcycle" ZICSR_OFF
                     : "=&r"(c[0])
                     : "r"(INHIBIT_ALL));
#endif

    // The other counters are read after the freeze in both versions
    c[1] = CSRR(minstret);
    c[2] = CSRR(mhpmcounter3);
    c[3] = CSRR(mhpmcounter4);
    c[4] = CSRR(mhpmcounter5);
    c[5] = CSRR(mhpmcounter6);
    c[6] = CSRR(mhpmcounter7);
    c[7] = CSRR(mhpmcounter8);
    c[8] = CSRR(mhpmcounter9);
    c[9] = CSRR(mhpmcounter10);

    printf("kernel: %u\n", (unsigned) result);
    printf("perf: mcycle %u\n", (unsigned) c[0]);
    printf("perf: minstret %u\n", (unsigned) c[1]);
    for (int e = 1; e <= 8; e++)
        printf("perf: event %d (%s) %u\n", e, names[e - 1],
               (unsigned) c[e + 1]);

    // Partition events: 1, 4, 5, 6, 7, 8
    uint32_t partition = c[2] + c[5] + c[6] + c[7] + c[8] + c[9];
    int exact = c[0] - c[1] == partition;
    printf(
        "partition: mcycle - minstret %s the sum of events 1, 4, 5, 6, 7, 8\n",
        exact ? "equals" : "differs from");
    // "perf:" lines vary with the model: check-model.sh leaves them out of the
    // comparison
    printf("perf: mcycle - minstret = %u, partition = %u\n",
           (unsigned) (c[0] - c[1]), (unsigned) partition);
    CSRW(mcountinhibit, 0);
    return exact ? 0 : 1;
}
