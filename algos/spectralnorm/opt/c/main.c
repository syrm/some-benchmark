// spectral-norm, opt table (SPEC.md §5.4, annex A.13): the single's algorithm (A(i, j) divided for
// each element, one scalar sum per row in the order j = 0 … n-1) and its vectors u, v, tmp, with
// family 1 only: the T = BENCH_CPU POSIX threads are created once instead of once per product. Each
// keeps the multi's block of contiguous rows [n*t/T, n*(t+1)/T) for the 40 products and waits for the
// other threads at a barrier before the next product. The barrier is a pthread mutex and condition
// variable with a phase counter, the algorithm of Rust's std Barrier: pthread_barrier_t is optional in
// POSIX and missing on macOS. The dot products and the output are computed on the main thread as in
// the single, so the result does not depend on T.

#include <math.h>
#include <pthread.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

typedef struct { int n, nt, from, to; double *u, *v, *tmp; } Job;

static struct { pthread_mutex_t lock; pthread_cond_t cond; int arrived, phase; } barrier = {
    PTHREAD_MUTEX_INITIALIZER, PTHREAD_COND_INITIALIZER, 0, 0};

static double A(int i, int j) { return 1.0 / ((i + j) * (i + j + 1) / 2 + i + 1); }

// Returns once all nt threads have called it in the current phase.
static void arrive_and_wait(int nt) {
    pthread_mutex_lock(&barrier.lock);
    int phase = barrier.phase;
    if (++barrier.arrived == nt) {
        barrier.arrived = 0;
        barrier.phase++;
        pthread_cond_broadcast(&barrier.cond);
    } else {
        while (barrier.phase == phase) pthread_cond_wait(&barrier.cond, &barrier.lock);
    }
    pthread_mutex_unlock(&barrier.lock);
}

// Rows from..to-1 of A·v (Aᵗ·v if transposed).
static void rows(const Job *job, const double *v, double *out, int transposed) {
    for (int i = job->from; i < job->to; i++) {
        double s = 0.0;
        for (int j = 0; j < job->n; j++) s += (transposed ? A(j, i) : A(i, j)) * v[j];
        out[i] = s;
    }
}

// One round: tmp = A·u, v = Aᵗ·tmp, tmp = A·v, u = Aᵗ·tmp, each product finished by every thread
// before the next starts.
static void *worker(void *arg) {
    const Job *job = arg;
    for (int r = 0; r < 10; r++) {
        rows(job, job->u, job->tmp, 0);
        arrive_and_wait(job->nt);
        rows(job, job->tmp, job->v, 1);
        arrive_and_wait(job->nt);
        rows(job, job->v, job->tmp, 0);
        arrive_and_wait(job->nt);
        rows(job, job->tmp, job->u, 1);
        arrive_and_wait(job->nt);
    }
    return NULL;
}

// T: BENCH_CPU when it holds a positive integer, else the number of logical processors.
static int threads(void) {
    const char *e = getenv("BENCH_CPU");
    int t = e ? atoi(e) : 0;
    return t > 0 ? t : (int)sysconf(_SC_NPROCESSORS_ONLN);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 5500;
    int nt = threads();
    double *u = malloc(n * sizeof *u), *v = calloc(n, sizeof *v), *tmp = calloc(n, sizeof *tmp);
    for (int i = 0; i < n; i++) u[i] = 1.0;
    pthread_t th[nt];
    Job jobs[nt];
    for (int t = 0; t < nt; t++) {
        jobs[t] = (Job){n, nt, (int)((long)n * t / nt), (int)((long)n * (t + 1) / nt), u, v, tmp};
        if (pthread_create(&th[t], NULL, worker, &jobs[t])) abort();
    }
    for (int t = 0; t < nt; t++) pthread_join(th[t], NULL);
    double vBv = 0.0, vv = 0.0;
    for (int i = 0; i < n; i++) {
        vBv += u[i] * v[i];
        vv += v[i] * v[i];
    }
    printf("%.9f\n", sqrt(vBv / vv));
    return 0;
}
