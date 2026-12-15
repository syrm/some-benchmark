// Thread ring, C version: C has no standard lightweight tasks, so libuv, the reference event loop
// of C (Node.js, Julia, Neovim), with its default loop on one thread. 503 tasks, each a libuv timer
// driven by its callback, linked by channels of capacity 1, pass a token n times: writing into a
// channel stores the token and wakes its reader (a timer of 0 ms, run at a later turn of the loop);
// the task that receives 0 is written. uv_run returns once no task is woken.
#include <stdio.h>
#include <stdlib.h>
#include <uv.h>

#define RING 503

typedef struct Task Task;
typedef struct { int full, value; Task *reader; } chan;
struct Task { uv_timer_t timer; int id; chan *in, *out; };   // timer first: a Task* is a uv_timer_t*

static Task tasks[RING];
static chan chans[RING];
static int done;

static void run(uv_timer_t *timer);

static void chan_put(chan *c, int v) {
    // shortcut: one token circulates, so a writer never finds its channel full; a queue of waiting
    // writers would be needed for more tokens.
    if (c->full) abort();
    c->value = v;
    c->full = 1;
    uv_timer_start(&c->reader->timer, run, 0, 0);
}

static void run(uv_timer_t *timer) {
    Task *t = (Task *)timer;
    int token = t->in->value;
    t->in->full = 0;
    if (token == 0) done = t->id;
    else chan_put(t->out, token - 1);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 5000000;
    uv_loop_t *loop = uv_default_loop();
    for (int i = 0; i < RING; i++) {   // task i + 1 reads channel i and writes channel i + 1
        uv_timer_init(loop, &tasks[i].timer);
        tasks[i].id = i + 1;
        tasks[i].in = &chans[i];
        tasks[i].out = &chans[(i + 1) % RING];
        chans[i].reader = &tasks[i];
    }
    chan_put(&chans[0], n);
    uv_run(loop, UV_RUN_DEFAULT);
    printf("%d\n", done);
    return 0;
}
