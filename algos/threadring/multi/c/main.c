// Thread ring, C version: C has no standard lightweight tasks, so 503 POSIX threads linked by
// channels of capacity 1 (a mutex and two condition variables each) pass a token n times; the
// thread that receives 0 is written.
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>

#define RING 503

typedef struct {
    pthread_mutex_t m;
    pthread_cond_t not_empty, not_full;
    int full, value;
} chan;

static void chan_init(chan *c) {
    pthread_mutex_init(&c->m, NULL);
    pthread_cond_init(&c->not_empty, NULL);
    pthread_cond_init(&c->not_full, NULL);
    c->full = 0;
}

static void chan_put(chan *c, int v) {
    pthread_mutex_lock(&c->m);
    while (c->full) pthread_cond_wait(&c->not_full, &c->m);
    c->value = v;
    c->full = 1;
    pthread_cond_signal(&c->not_empty);
    pthread_mutex_unlock(&c->m);
}

static int chan_take(chan *c) {
    pthread_mutex_lock(&c->m);
    while (!c->full) pthread_cond_wait(&c->not_empty, &c->m);
    int v = c->value;
    c->full = 0;
    pthread_cond_signal(&c->not_full);
    pthread_mutex_unlock(&c->m);
    return v;
}

static chan chans[RING], done;

static void *task(void *arg) {
    int id = (int)(long)arg;
    chan *in = &chans[id - 1], *out = &chans[id % RING];
    for (;;) {
        int t = chan_take(in);
        if (t == 0) {
            chan_put(&done, id);
            return NULL;
        }
        chan_put(out, t - 1);
    }
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 5000000;
    for (int i = 0; i < RING; i++) chan_init(&chans[i]);
    chan_init(&done);
    for (long i = 0; i < RING; i++) {
        pthread_t t;
        if (pthread_create(&t, NULL, task, (void *)(i + 1)) != 0) { perror("pthread_create"); return 1; }
        pthread_detach(t);
    }
    chan_put(&chans[0], n);
    printf("%d\n", chan_take(&done));
    return 0;
}
