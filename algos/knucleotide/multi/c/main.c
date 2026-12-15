/* k-nucleotide, multithreaded, the plain algorithm of the multi-thread table (see
 * multi/README.md): the single-thread algorithm, whose count of each length k is split into
 * BENCH_CPU contiguous runs of positions, one thread per run (created then joined for every k),
 * each counting into its own hash table; the main thread then adds the tables together.
 * C has no standard hash table: khash (klib), the reference one of its ecosystem. */
#include <ctype.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

#include "khash.h"   /* klib, MIT: the reference hash table of C (C has none of its own) */

typedef struct { uint64_t key; uint32_t count; } Entry;
KHASH_MAP_INIT_INT64(kmer, uint32_t)   /* default hash of khash for 64-bit keys */
typedef khash_t(kmer) Table;

static void table_add(Table *t, uint64_t key, uint32_t n) {
    int absent;
    khint_t i = kh_put(kmer, t, key, &absent);
    if (absent) kh_value(t, i) = 0;
    kh_value(t, i) += n;
}

static uint32_t table_get(const Table *t, uint64_t key) {
    khint_t i = kh_get(kmer, t, key);
    return i == kh_end(t) ? 0 : kh_value(t, i);
}

static int code[256];

static void count(const unsigned char *seq, int k, size_t first, size_t last, Table *t) {
    for (size_t i = first; i < last; i++) {
        uint64_t key = 0;
        for (int j = 0; j < k; j++) key = key * 4 + (uint64_t)code[seq[i + j]];
        table_add(t, key, 1);
    }
}

typedef struct { const unsigned char *seq; int k; size_t first, last; Table *table; } Job;

static void *run(void *arg) {
    Job *job = arg;
    job->table = kh_init(kmer);
    count(job->seq, job->k, job->first, job->last, job->table);
    return NULL;
}

static int threads(void) {
    const char *e = getenv("BENCH_CPU");
    int t = e ? atoi(e) : 0;
    return t > 0 ? t : (int)sysconf(_SC_NPROCESSORS_ONLN);
}

static Table *table_of(const unsigned char *seq, size_t len, int k) {
    size_t positions = len >= (size_t)k ? len - k + 1 : 0;
    int nt = threads();
    pthread_t th[nt];
    Job *jobs = malloc(nt * sizeof(Job));
    for (int i = 0; i < nt; i++) {
        jobs[i] = (Job){seq, k, positions * i / nt, positions * (i + 1) / nt, NULL};
        pthread_create(&th[i], NULL, run, &jobs[i]);
    }
    for (int i = 0; i < nt; i++) pthread_join(th[i], NULL);
    Table *t = jobs[0].table;
    uint64_t key;
    uint32_t c;
    for (int i = 1; i < nt; i++) {
        kh_foreach(jobs[i].table, key, c, table_add(t, key, c));
        kh_destroy(kmer, jobs[i].table);
    }
    free(jobs);
    return t;
}

static int by_count(const void *a, const void *b) {
    const Entry *x = a, *y = b;
    if (x->count != y->count) return x->count < y->count ? 1 : -1;
    return x->key < y->key ? -1 : x->key > y->key;
}

static void frequencies(const unsigned char *seq, size_t len, int k) {
    Table *t = table_of(seq, len, k);
    Entry *e = malloc(kh_size(t) * sizeof(Entry));
    size_t n = 0;
    uint64_t key;
    uint32_t c;
    kh_foreach(t, key, c, (e[n].key = key, e[n++].count = c));
    qsort(e, n, sizeof(Entry), by_count);
    double total = (double)(len - k + 1);
    for (size_t i = 0; i < n; i++) {
        char text[32];
        for (int j = 0; j < k; j++) text[j] = "ACGT"[(e[i].key >> (2 * (k - 1 - j))) & 3];
        text[k] = 0;
        printf("%s %.3f\n", text, 100.0 * e[i].count / total);
    }
    printf("\n");
    free(e);
    kh_destroy(kmer, t);
}

static void occurrences(const unsigned char *seq, size_t len, const char *motif) {
    int k = (int)strlen(motif);
    Table *t = table_of(seq, len, k);
    uint64_t key = 0;
    for (int j = 0; j < k; j++) key = key * 4 + (uint64_t)code[(unsigned char)motif[j]];
    printf("%u\t%s\n", table_get(t, key), motif);
    kh_destroy(kmer, t);
}

int main(void) {
    code['A'] = 0, code['C'] = 1, code['G'] = 2, code['T'] = 3;
    size_t size = 0, cap = 1 << 16;
    unsigned char *in = malloc(cap);
    for (size_t n; (n = fread(in + size, 1, cap - size, stdin)) > 0;) {
        size += n;
        if (size == cap) in = realloc(in, cap *= 2);
    }
    unsigned char *seq = malloc(size + 1);
    size_t len = 0;
    int inside = 0;
    for (size_t pos = 0; pos < size;) {
        unsigned char *nl = memchr(in + pos, '\n', size - pos);
        size_t end = nl ? (size_t)(nl - in) : size;
        if (in[pos] == '>') {
            if (inside) break;
            inside = end - pos >= 6 && memcmp(in + pos, ">THREE", 6) == 0;
        } else if (inside) {
            for (size_t i = pos; i < end; i++) seq[len++] = (unsigned char)toupper(in[i]);
        }
        pos = end + 1;
    }
    frequencies(seq, len, 1);
    frequencies(seq, len, 2);
    const char *motifs[] = {"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"};
    for (int m = 0; m < 5; m++) occurrences(seq, len, motifs[m]);
    return 0;
}
