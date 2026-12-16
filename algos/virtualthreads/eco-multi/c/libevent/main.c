// virtualthreads, écosystème eco-multi (SPEC.md, annexe A.15), with libevent 2.1: one event loop
// on the main thread. Task i is an event with no file descriptor and no condition,
// event_new(base, -1, 0, task, i), whose callback argument holds i. Main creates the n events,
// all alive together, then opens the latch: it activates each event by hand with event_active.
// event_base_dispatch runs their callbacks, each adding i to the sum, and returns when no event is
// left: the n tasks are done. One thread: the program does not read BENCH_CPU.
#include <event2/event.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static unsigned long long sum; // the loop runs one callback at a time: a plain variable is enough

static void task(evutil_socket_t fd, short what, void *i) { sum += (uintptr_t) i; }

int main(int argc, char **argv) {
    unsigned long long n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000000;
    struct event_base *base = event_base_new();
    struct event **tasks = malloc(n * sizeof *tasks);
    if (!base || !tasks) abort();
    for (unsigned long long i = 0; i < n; i++)
        if (!(tasks[i] = event_new(base, -1, 0, task, (void *) (uintptr_t) i))) abort();
    for (unsigned long long i = 0; i < n; i++) event_active(tasks[i], 0, 0);
    if (event_base_dispatch(base) < 0) abort();
    for (unsigned long long i = 0; i < n; i++) event_free(tasks[i]);
    printf("virtual threads: %llu, sum: %llu\n", n, sum);
    return 0;
}
