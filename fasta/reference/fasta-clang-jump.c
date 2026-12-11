/* Benchmarks Game fasta, multithreaded without any sequential section: a port to C of the Rust
 * program reference-rust/fasta-rust-jump (itself a port of the Tenor program src-threads-jump),
 * same algorithm (not a Benchmarks Game program).
 *
 * The random sequences are cut into blocks of 16384 lines and each block computes the generator
 * state at its start by an exact jump-ahead (the generator is an affine map modulo IM, so n steps
 * are one affine map, composed by squaring). Inside a block: 12-lane LCG with the 12-step jump and
 * a selection table (one load per nucleotide). Worker threads (BENCH_CPU, else the available
 * processors) take the blocks in turn; only the output is ordered: a block is written after the
 * previous one, and its writer wakes only the worker of the next block. */
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#define IM 139968u
#define IA 3877u
#define IC 29573u
/* Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^32 before the %). */
#define A12 2449u
#define C12 133476u
/* Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968). */
#define INV_IA 80941u
#define LINE 60
#define BLOCK_LINES 16384
#define BLOCK ((size_t) BLOCK_LINES * LINE)
#define REPEAT_TILES 16

static const char ALU[] =
    "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG"
    "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA"
    "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT"
    "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA"
    "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG"
    "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC"
    "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

static void write_all(const void *data, size_t len) {
    const char *p = data;
    while (len > 0) {
        ssize_t w = write(1, p, len);
        if (w <= 0) exit(1);
        p += w;
        len -= (size_t) w;
    }
}

/* Previous LCG state: inverse of s -> (s * IA + IC) % IM. */
static uint32_t prev_seed(uint32_t s) {
    return (uint32_t) (((uint64_t) s + (IM - IC)) * INV_IA % IM);
}

/* The generator state n steps after s: the affine map s -> (IA * s + IC) % IM applied n times. */
static uint32_t jump(uint32_t s, uint64_t n) {
    uint64_t a = 1, c = 0, ba = IA, bc = IC;
    while (n > 0) {
        if (n & 1) {
            a = ba * a % IM;
            c = (ba * c + bc) % IM;
        }
        bc = (ba * bc + bc) % IM;
        ba = ba * ba % IM;
        n >>= 1;
    }
    return (uint32_t) ((a * s + c) % IM);
}

/* Nucleotide selected for each generator output r: the first symbol whose cumulative probability
 * exceeds r / IM (the last symbol if none does). */
static uint8_t *selection_table(const char *symbols, const double *probabilities) {
    uint8_t *table = malloc(IM);
    size_t count = strlen(symbols), j = 0;
    double sum = probabilities[0];
    for (uint32_t i = 0; i < IM; i++) {
        double r = (double) i / IM;
        while (j + 1 < count && r >= sum) sum += probabilities[++j];
        table[i] = (uint8_t) symbols[j];
    }
    return table;
}

/* The ALU sequence repeated over count nucleotides, in lines of 60. */
static void repeat(const char *header, size_t count) {
    write_all(header, strlen(header));
    size_t len = strlen(ALU), period_bytes = len * (LINE + 1);
    char *tiled = malloc(period_bytes * REPEAT_TILES), *p = tiled;
    for (size_t line = 0; line < len; line++) {
        for (size_t c = 0; c < LINE; c++) *p++ = ALU[(line * LINE + c) % len];
        *p++ = '\n';
    }
    for (size_t t = 1; t < REPEAT_TILES; t++) memcpy(tiled + t * period_bytes, tiled, period_bytes);
    size_t periods = count / (len * LINE);
    for (size_t i = 0; i < periods / REPEAT_TILES; i++) write_all(tiled, period_bytes * REPEAT_TILES);
    write_all(tiled, periods % REPEAT_TILES * period_bytes);
    size_t rest = count - periods * len * LINE;
    write_all(tiled, rest + rest / LINE);
    if (rest % LINE != 0) write_all("\n", 1);
    free(tiled);
}

/* Fills lines of 60 nucleotides (each followed by its newline, already in place) that follow
 * state s: 12 independent lanes, each advanced by the 12-step jump. */
static void fill_lines(uint8_t *buffer, size_t lines, uint32_t s, const uint8_t *table) {
    uint32_t lanes[12];
    lanes[11] = s;
    for (int j = 10; j >= 0; j--) lanes[j] = prev_seed(lanes[j + 1]);
    for (size_t l = 0; l < lines; l++) {
        uint8_t *out = buffer + l * (LINE + 1);
        for (int g = 0; g < LINE; g += 12)
            for (int k = 0; k < 12; k++) {
                lanes[k] = (lanes[k] * A12 + C12) % IM;
                out[g + k] = table[lanes[k]];
            }
    }
}

/* One random sequence, shared by its workers. */
typedef struct {
    uint32_t seed;
    size_t count, blocks;
    const uint8_t *table;
    int workers;
    size_t next; /* block whose turn it is to be written */
    pthread_mutex_t *locks;
    pthread_cond_t *signals;
} Sequence;

typedef struct {
    Sequence *seq;
    int first;
} Worker;

static void *work(void *arg) {
    Worker *w = arg;
    Sequence *q = w->seq;
    uint8_t *buffer = malloc((size_t) BLOCK_LINES * (LINE + 1));
    for (size_t l = 0; l < BLOCK_LINES; l++) buffer[l * (LINE + 1) + LINE] = '\n';
    for (size_t b = (size_t) w->first; b < q->blocks; b += (size_t) q->workers) {
        size_t start = b * BLOCK, len = q->count - start < BLOCK ? q->count - start : BLOCK;
        uint32_t s = jump(q->seed, start);
        size_t lines = len / LINE, bytes = lines * (LINE + 1), rem = len - lines * LINE;
        fill_lines(buffer, lines, s, q->table);
        if (rem > 0) {
            /* Last block only: the final partial line, one step at a time. */
            uint32_t t = jump(s, lines * LINE);
            for (size_t i = 0; i < rem; i++) {
                t = (t * IA + IC) % IM;
                buffer[bytes + i] = q->table[t];
            }
            buffer[bytes + rem] = '\n';
            bytes += rem + 1;
        }
        pthread_mutex_lock(&q->locks[w->first]);
        while (__atomic_load_n(&q->next, __ATOMIC_ACQUIRE) != b)
            pthread_cond_wait(&q->signals[w->first], &q->locks[w->first]);
        pthread_mutex_unlock(&q->locks[w->first]);
        /* Only the worker of block b gets here while next == b. */
        write_all(buffer, bytes);
        int after = (int) ((b + 1) % (size_t) q->workers);
        pthread_mutex_lock(&q->locks[after]);
        __atomic_store_n(&q->next, b + 1, __ATOMIC_RELEASE);
        pthread_cond_signal(&q->signals[after]);
        pthread_mutex_unlock(&q->locks[after]);
    }
    free(buffer);
    return NULL;
}

/* Writes count nucleotides drawn from table, after generator state seed, with threads workers. */
static void random_sequence(const char *header, uint32_t seed, size_t count, const uint8_t *table,
                            int threads) {
    write_all(header, strlen(header));
    size_t blocks = (count + BLOCK - 1) / BLOCK;
    int n = (size_t) threads < blocks ? threads : (int) blocks;
    if (n == 0) return;
    Sequence q = {seed, count, blocks, table, n, 0, malloc(n * sizeof(pthread_mutex_t)),
                  malloc(n * sizeof(pthread_cond_t))};
    pthread_t *ids = malloc(n * sizeof(pthread_t));
    Worker *workers = malloc(n * sizeof(Worker));
    for (int i = 0; i < n; i++) {
        pthread_mutex_init(&q.locks[i], NULL);
        pthread_cond_init(&q.signals[i], NULL);
    }
    for (int i = 0; i < n; i++) {
        workers[i] = (Worker) {&q, i};
        pthread_create(&ids[i], NULL, work, &workers[i]);
    }
    for (int i = 0; i < n; i++) pthread_join(ids[i], NULL);
    free(ids);
    free(workers);
    free(q.locks);
    free(q.signals);
}

/* BENCH_CPU (benchmark harness) when it holds a positive number, else the available processors. */
static int bench_cpu(void) {
    const char *value = getenv("BENCH_CPU");
    int n = value ? atoi(value) : 0;
    if (n > 0) return n;
    long p = sysconf(_SC_NPROCESSORS_ONLN);
    return p > 0 ? (int) p : 1;
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? (size_t) atoll(argv[1]) : 1000;
    int threads = bench_cpu();
    repeat(">ONE Homo sapiens alu\n", n * 2);
    static const double iub_p[] = {0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02,
                                   0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02};
    uint8_t *iub = selection_table("acgtBDHKMNRSVWY", iub_p);
    uint32_t seed = 42;
    random_sequence(">TWO IUB ambiguity codes\n", seed, n * 3, iub, threads);
    seed = jump(seed, n * 3);
    static const double homo_p[] = {0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008};
    uint8_t *homo = selection_table("acgt", homo_p);
    random_sequence(">THREE Homo sapiens frequency\n", seed, n * 5, homo, threads);
    free(iub);
    free(homo);
    return 0;
}
