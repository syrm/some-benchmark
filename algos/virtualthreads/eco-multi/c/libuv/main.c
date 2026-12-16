// virtualthreads, écosystème eco-multi (SPEC.md, annexe A.15), with libuv: one event loop (the
// default loop) on the main thread. Task i is an async handle, uv_async_t, the libuv handle woken
// by hand, with no file descriptor of its own; its data field holds i. Main initializes the n
// handles with uv_async_init, all alive together, then opens the latch: it wakes each one with
// uv_async_send. uv_run runs their callbacks, each adding i to the sum and closing its handle
// (uv_close, whose callback frees it), and returns when no handle is left: the n tasks are done.
// One thread: the program does not read BENCH_CPU.
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <uv.h>

static unsigned long long sum; // the loop runs one callback at a time: a plain variable is enough

static void release(uv_handle_t *h) { free(h); }

static void task(uv_async_t *h) {
    sum += (uintptr_t) h->data;
    uv_close((uv_handle_t *) h, release);
}

int main(int argc, char **argv) {
    unsigned long long n = argc > 1 ? strtoull(argv[1], NULL, 10) : 1000000;
    uv_loop_t *loop = uv_default_loop();
    uv_async_t **tasks = malloc(n * sizeof *tasks);
    if (!loop || !tasks) abort();
    for (unsigned long long i = 0; i < n; i++) {
        if (!(tasks[i] = malloc(sizeof **tasks)) || uv_async_init(loop, tasks[i], task)) abort();
        tasks[i]->data = (void *) (uintptr_t) i;
    }
    for (unsigned long long i = 0; i < n; i++)
        if (uv_async_send(tasks[i])) abort();
    if (uv_run(loop, UV_RUN_DEFAULT)) abort();
    printf("virtual threads: %llu, sum: %llu\n", n, sum);
    return 0;
}
