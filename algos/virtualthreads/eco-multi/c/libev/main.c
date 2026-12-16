// virtualthreads, écosystème eco-multi (SPEC.md, annexe A.15), with libev 4: one event loop (the
// default loop) on the main thread. Task i is a bare watcher, ev_watcher, with no file descriptor
// or other event source, set up by ev_init and never started; its data field holds i. Main creates
// the n watchers, all alive together, then opens the latch: it feeds each one an event by hand
// with ev_feed_event (EV_CUSTOM, the event type left to users). ev_run runs their callbacks, each
// adding i to the sum and freeing its watcher, and returns when no watcher is pending or active:
// the n tasks are done. One thread: the program does not read BENCH_CPU.
#include <ev.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

static unsigned long long sum; // the loop runs one callback at a time: a plain variable is enough

static void task(struct ev_loop *loop, ev_watcher *w, int revents) {
    sum += (uintptr_t) w->data;
    free(w); // no longer pending once its callback runs
}

int main(int argc, char **argv) {
    unsigned long long n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000000;
    struct ev_loop *loop = EV_DEFAULT;
    ev_watcher **tasks = malloc(n * sizeof *tasks);
    if (!loop || !tasks) abort();
    for (unsigned long long i = 0; i < n; i++) {
        if (!(tasks[i] = malloc(sizeof **tasks))) abort();
        ev_init(tasks[i], task);
        tasks[i]->data = (void *) (uintptr_t) i;
    }
    for (unsigned long long i = 0; i < n; i++) ev_feed_event(loop, tasks[i], EV_CUSTOM);
    ev_run(loop, 0);
    printf("virtual threads: %llu, sum: %llu\n", n, sum);
    return 0;
}
