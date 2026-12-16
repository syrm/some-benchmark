/* fannkuch-redux, opt table (SPEC.md §5.4, annex A.3): the single's algorithm and arrays (each
 * permutation copied into perm and flipped element by element), with family 1 only, a dynamic split:
 * the n! permutations, numbered in the single's counting order, are cut into 256 blocks of
 * contiguous indices per thread, which T = BENCH_CPU POSIX threads take one after the other from a
 * C11 atomic counter, so that a thread done early takes the blocks left. Each block rebuilds the
 * generator state at its first index (factorial number system), as the multi does; the sign of a
 * permutation's flips in the checksum follows its global index, and the integer sums make the
 * output independent of the split. */
#include <inttypes.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>

typedef struct { int64_t checksum; int maxFlips; } Result;

/* bloc(first, last) of the annex (multi table): the permutations of indices first .. last-1. */
static Result block(int n, int64_t first, int64_t last) {
    Result res = {0, 0};
    if (first >= last) return res;
    int perm[16], perm1[16], count[16];
    for (int i = 0; i < n; i++) perm1[i] = i;
    int64_t idx = first, f = 1;
    for (int i = 2; i < n; i++) f *= i;
    for (int i = n - 1; i >= 1; i--) {
        int64_t d = idx / f;
        idx %= f;
        count[i] = i + 1 - (int)d;
        for (int64_t s = 0; s < d; s++) {
            int p0 = perm1[0];
            for (int j = 0; j < i; j++) perm1[j] = perm1[j + 1];
            perm1[i] = p0;
        }
        f /= i;
    }
    int r = 1;
    for (int64_t p = first;; p++) {
        for (int i = 0; i < n; i++) perm[i] = perm1[i];
        int flips = 0, k;
        while ((k = perm[0]) != 0) {
            for (int i = 0; i < (k + 1) / 2; i++) { int t = perm[i]; perm[i] = perm[k - i]; perm[k - i] = t; }
            flips++;
        }
        if (flips > res.maxFlips) res.maxFlips = flips;
        res.checksum += p % 2 == 0 ? flips : -flips;
        if (p + 1 == last) return res;
        for (;;) {
            int p0 = perm1[0];
            for (int i = 0; i < r; i++) perm1[i] = perm1[i + 1];
            perm1[r] = p0;
            if (--count[r] > 0) break;
            r++;
        }
        while (r != 1) { count[r - 1] = r; r--; }
    }
}

/* Set before the threads start: n, n!, the number of blocks, and the next block to take. */
static int n;
static int64_t total, blocks;
static _Atomic int64_t next;

typedef struct { pthread_t thread; Result res; } Worker;

static void *work(void *arg) {
    Worker *w = arg;
    for (;;) {
        int64_t b = atomic_fetch_add_explicit(&next, 1, memory_order_relaxed);
        if (b >= blocks) return NULL;
        Result r = block(n, total * b / blocks, total * (b + 1) / blocks);
        w->res.checksum += r.checksum;
        if (r.maxFlips > w->res.maxFlips) w->res.maxFlips = r.maxFlips;
    }
}

/* T of the annex: BENCH_CPU when it holds a positive integer, else the logical processors. */
static int threads(void) {
    const char *e = getenv("BENCH_CPU");
    char *end;
    long t = e ? strtol(e, &end, 10) : 0;
    return t > 0 && *end == '\0' ? (int)t : (int)sysconf(_SC_NPROCESSORS_ONLN);
}

int main(int argc, char **argv) {
    n = argc > 1 ? atoi(argv[1]) : 11;
    int nt = threads(), maxFlips = 0;
    int64_t checksum = 0;
    total = 1;
    for (int i = 2; i <= n; i++) total *= i;
    /* 256 blocks per thread: the threads end within one block (1/256 of a share) of each other,
     * and rebuilding the state at a block start costs only a few hundred moves. */
    blocks = 256 * (int64_t)nt;
    Worker *workers = calloc(nt, sizeof *workers);
    for (int t = 0; t < nt; t++) {
        if (pthread_create(&workers[t].thread, NULL, work, &workers[t]) != 0) {
            fprintf(stderr, "pthread_create failed\n");
            return 1;
        }
    }
    for (int t = 0; t < nt; t++) {
        pthread_join(workers[t].thread, NULL);
        checksum += workers[t].res.checksum;
        if (workers[t].res.maxFlips > maxFlips) maxFlips = workers[t].res.maxFlips;
    }
    printf("%" PRId64 "\nPfannkuchen(%d) = %d\n", checksum, n, maxFlips);
    return 0;
}
