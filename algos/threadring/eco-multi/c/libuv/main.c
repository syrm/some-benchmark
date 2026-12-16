// threadring, écosystème eco-multi (SPEC.md, annexe A.14), with libuv: 503 tasks, numbered 1 to
// 503, linked in a ring by 503 channels of capacity 1. Task i reads channel i and writes token - 1
// into channel i + 1, the last task into the first channel; the task that reads 0 signals its number
// and ends. main writes n into the first channel, runs the loop and prints the signaled number.
// The loop runs on the main thread (uv_run, which returns once no handle is active). A task is an
// idle handle, the libuv event without file descriptor that the loop runs at its next iteration
// once started; writing into a channel wakes its reader by starting that handle by hand
// (uv_idle_start), and the callback, one pass of the task, stops it (uv_idle_stop).
#include <stdio.h>
#include <stdlib.h>
#include <uv.h>

#define RING 503

// Index k is task k + 1 and the channel it reads. A channel holds one token, and is full while the
// handle of its reader is started.
static int channel[RING];
static uv_idle_t task[RING];
static int signaled;

static void run(uv_idle_t *self);

// Writes the token into channel k and wakes its reader.
static void put(int k, int token) {
    channel[k] = token;
    uv_idle_start(&task[k], run);
}

// One pass of task k + 1: reads its channel, signals on 0, else writes token - 1 into the next one.
static void run(uv_idle_t *self) {
    uv_idle_stop(self);
    int k = (int) (self - task);
    int token = channel[k];
    if (token == 0)
        signaled = k + 1;
    else
        put((k + 1) % RING, token - 1);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 5000000;
    uv_loop_t *loop = uv_default_loop();
    for (int k = 0; k < RING; k++)
        uv_idle_init(loop, &task[k]);
    put(0, n);
    uv_run(loop, UV_RUN_DEFAULT);
    printf("%d\n", signaled);
    return 0;
}
