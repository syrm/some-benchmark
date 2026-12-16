// threadring, écosystème eco-multi (SPEC.md, annexe A.14), with libevent: 503 tasks, numbered 1 to
// 503, linked in a ring by 503 channels of capacity 1. Task i reads channel i and writes token - 1
// into channel i + 1, the last task into the first channel; the task that reads 0 signals its number
// and ends. main writes n into the first channel, runs the loop and prints the signaled number.
// The loop runs on the main thread (event_base_dispatch, which returns once no event is active). A
// task is an event without file descriptor (event_new with fd -1 and no condition) whose callback is
// one pass of the task; writing into a channel wakes its reader by activating that event by hand
// (event_active).
#include <event2/event.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

#define RING 503

// Index k is task k + 1 and the channel it reads. A channel holds one token, and is full while the
// event of its reader is active.
static int channel[RING];
static struct event *task[RING];
static int signaled;

// Writes the token into channel k and wakes its reader.
static void put(int k, int token) {
    channel[k] = token;
    event_active(task[k], 0, 0);
}

// One pass of task k + 1: reads its channel, signals on 0, else writes token - 1 into the next one.
static void run(evutil_socket_t fd, short what, void *arg) {
    int k = (int) (intptr_t) arg;
    int token = channel[k];
    if (token == 0)
        signaled = k + 1;
    else
        put((k + 1) % RING, token - 1);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 5000000;
    struct event_base *base = event_base_new();
    for (int k = 0; k < RING; k++)
        task[k] = event_new(base, -1, 0, run, (void *) (intptr_t) k);
    put(0, n);
    event_base_dispatch(base);
    printf("%d\n", signaled);
    return 0;
}
