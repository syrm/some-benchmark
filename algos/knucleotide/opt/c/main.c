/* k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
 * tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time in two OpenMP loops of BENCH_CPU threads
 * (schedule dynamic): first the positions of every k cut into BENCH_CPU blocks, each counted into a
 * table of its own, all the blocks taken one by one, longest k first; then for every k, largest
 * first, its block tables added into one complete table, whose lines go into a memory stream
 * (open_memstream) printed in order at the end. No table is counted on a single thread, and the
 * threads stay busy until the last block. Sequence THREE read from standard input; for each
 * length k, every k-mer coded
 * on 2 bits per nucleotide in a 64-bit key (a loop of k at every position) and counted in a hash
 * table. C has no standard hash table: khash (klib), the reference one of its ecosystem. */
#include <ctype.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <unistd.h>
#include <string.h>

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

/* Adds the counts of table b into table a, then frees b. */
static void merge(Table *a, Table *b) {
    uint64_t key;
    uint32_t c;
    kh_foreach(b, key, c, table_add(a, key, c));
    kh_destroy(kmer, b);
}

static int by_count(const void *a, const void *b) {
    const Entry *x = a, *y = b;
    if (x->count != y->count) return x->count < y->count ? 1 : -1;
    return x->key < y->key ? -1 : x->key > y->key;
}

static void frequencies(FILE *out, Table *t, size_t len, int k) {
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
        fprintf(out, "%s %.3f\n", text, 100.0 * e[i].count / total);
    }
    fprintf(out, "\n");
    free(e);
    kh_destroy(kmer, t);
}

static void occurrences(FILE *out, Table *t, const char *motif) {
    int k = (int)strlen(motif);
    uint64_t key = 0;
    for (int j = 0; j < k; j++) key = key * 4 + (uint64_t)code[(unsigned char)motif[j]];
    fprintf(out, "%u\t%s\n", table_get(t, key), motif);
    kh_destroy(kmer, t);
}

static int threads(void) {
    const char *e = getenv("BENCH_CPU");
    int t = e ? atoi(e) : 0;
    return t > 0 ? t : (int)sysconf(_SC_NPROCESSORS_ONLN);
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
    const char *motifs[] = {"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"};
    char *text[7];
    size_t size_of[7];
    /* Job j: frequencies(1), frequencies(2), then the five motifs, of length k_of[j]. */
    int k_of[7] = {1, 2, 3, 4, 6, 12, 18}, nt = threads();
    Table **tables = malloc(7 * (size_t)nt * sizeof(Table *));   /* tables[j * nt + b]: block b of job j */
    /* Counting: block b of job j covers the positions n*b/nt .. n*(b+1)/nt, longest k first. */
    #pragma omp parallel for num_threads(nt) schedule(dynamic, 1)
    for (int i = 0; i < 7 * nt; i++) {
        int j = 6 - i / nt, b = i % nt, k = k_of[j];
        size_t n = len >= (size_t)k ? len - k + 1 : 0;
        tables[j * nt + b] = kh_init(kmer);
        count(seq, k, n * b / nt, n * (b + 1) / nt, tables[j * nt + b]);
    }
    /* Adding up: the block tables of each job into one complete table, largest first. */
    #pragma omp parallel for num_threads(nt) schedule(dynamic, 1)
    for (int i = 0; i < 7; i++) {
        int j = 6 - i;
        Table *t = tables[j * nt];
        for (int b = 1; b < nt; b++) merge(t, tables[j * nt + b]);
        FILE *out = open_memstream(&text[j], &size_of[j]);
        if (j < 2) frequencies(out, t, len, j + 1);
        else occurrences(out, t, motifs[j - 2]);
        fclose(out);
    }
    for (int j = 0; j < 7; j++) {
        fwrite(text[j], 1, size_of[j], stdout);
        free(text[j]);
    }
    return 0;
}
