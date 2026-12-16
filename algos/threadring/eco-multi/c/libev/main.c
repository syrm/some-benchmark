// threadring, écosystème eco-multi (SPEC.md, annexe A.14), with libev: 503 tasks, numbered 1 to
// 503, linked in a ring by 503 channels of capacity 1. Task i reads channel i and writes token - 1
// into channel i + 1, the last task into the first channel; the task that reads 0 signals its number
// and ends. main writes n into the first channel, runs the loop and prints the signaled number.
// The loop runs on the main thread (ev_run on the default loop, which returns once no event is
// pending and no watcher is active). A task is a watcher without file descriptor (the base type
// ev_watcher, set up by ev_init and never started) whose callback is one pass of the task; writing
// into a channel wakes its reader by feeding an event to that watcher by hand (ev_feed_event, with
// EV_CUSTOM, the event that libev leaves to user code).
#include <ev.h>
#include <stdio.h>
#include <stdlib.h>

#define RING 503

// Index k is task k + 1 and the channel it reads. A channel holds one token, and is full while the
// watcher of its reader has a pending event.
static int channel[RING];
static ev_watcher task[RING];
static int signaled;

// Writes the token into channel k and wakes its reader.
static void put(struct ev_loop *loop, int k, int token) {
    channel[k] = token;
    ev_feed_event(loop, &task[k], EV_CUSTOM);
}

// One pass of task k + 1: reads its channel, signals on 0, else writes token - 1 into the next one.
static void run(struct ev_loop *loop, ev_watcher *self, int revents) {
    int k = (int) (self - task);
    int token = channel[k];
    if (token == 0)
        signaled = k + 1;
    else
        put(loop, (k + 1) % RING, token - 1);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 5000000;
    struct ev_loop *loop = EV_DEFAULT;
    for (int k = 0; k < RING; k++)
        ev_init(&task[k], run);
    put(loop, 0, n);
    ev_run(loop, 0);
    printf("%d\n", signaled);
    return 0;
}
