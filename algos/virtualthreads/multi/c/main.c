// Virtual threads benchmark, C version: C has no standard lightweight tasks, so n POSIX threads
// (detached) each yield 10 times, sleep 1 ms, then add their index to an atomic sum; main waits
// for all of them with a counter under a mutex and a condition variable.
#include <pthread.h>
#include <sched.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <time.h>

static atomic_llong sum;
static pthread_mutex_t m = PTHREAD_MUTEX_INITIALIZER;
static pthread_cond_t all_done = PTHREAD_COND_INITIALIZER;
static long remaining;

static void *task(void *arg) {
    long i = (long)arg;
    for (int k = 0; k < 10; k++) sched_yield();
    struct timespec ms = {0, 1000000};
    nanosleep(&ms, NULL);
    atomic_fetch_add(&sum, i);
    pthread_mutex_lock(&m);
    if (--remaining == 0) pthread_cond_signal(&all_done);
    pthread_mutex_unlock(&m);
    return NULL;
}

int main(int argc, char **argv) {
    long n = argc > 1 ? atol(argv[1]) : 100000;
    remaining = n;
    for (long i = 0; i < n; i++) {
        pthread_t t;
        if (pthread_create(&t, NULL, task, (void *)i) != 0) { perror("pthread_create"); return 1; }
        pthread_detach(t);
    }
    pthread_mutex_lock(&m);
    while (remaining > 0) pthread_cond_wait(&all_done, &m);
    pthread_mutex_unlock(&m);
    printf("virtual threads: %ld, sum: %lld\n", n, (long long)atomic_load(&sum));
    return 0;
}
