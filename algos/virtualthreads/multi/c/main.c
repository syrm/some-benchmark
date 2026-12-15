// Virtual threads benchmark, C version: C has no standard lightweight tasks, so libuv, the
// reference event loop of C (Node.js, Julia, Neovim), with its default loop on one thread. A task
// is a libuv timer driven by its callback (the state machine a compiler makes of an async
// function): it yields 10 times (a timer of 0 ms, run at a later turn of the loop, behind the other
// ready tasks), sleeps 1 ms (a timer of 1 ms), then adds its index to the sum (one thread: a plain
// sum). All the tasks are started before the loop runs; uv_run returns once none is left.
#include <stdio.h>
#include <stdlib.h>
#include <uv.h>

typedef struct { uv_timer_t timer; long i; int yields; } Task;   // timer first: a Task* is a uv_timer_t*

static long long sum;

static void step(uv_timer_t *timer) {
    Task *t = (Task *)timer;
    if (t->yields < 10) {
        t->yields++;
        uv_timer_start(timer, step, 0, 0);
    } else if (t->yields == 10) {
        t->yields++;
        uv_timer_start(timer, step, 1, 0);
    } else {
        sum += t->i;
    }
}

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 100000;
    uv_loop_t *loop = uv_default_loop();
    Task *tasks = malloc(n * sizeof(Task));
    if (!tasks) { perror("malloc"); return 1; }
    for (long i = 0; i < n; i++) {
        uv_timer_init(loop, &tasks[i].timer);
        tasks[i].i = i;
        tasks[i].yields = 1;   // the first yield
        uv_timer_start(&tasks[i].timer, step, 0, 0);
    }
    uv_run(loop, UV_RUN_DEFAULT);
    printf("virtual threads: %ld, sum: %lld\n", n, sum);
    return 0;
}
