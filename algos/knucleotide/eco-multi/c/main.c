/* k-nucleotide, eco-multi table (SPEC.md, annex A.7): the algorithm of the eco-single table, whose
 * count of each length k is split into T = BENCH_CPU contiguous blocks of positions, one standard
 * thread per block (pthread_create, then pthread_join, for every k), each counting into its own
 * uthash table; the main thread then adds every entry of tables 1..T-1 into table 0 (an entry
 * whose key table 0 lacks moves into it). uthash (header uthash.h) is the dominant hash table of C
 * (SPEC.md, section 6.4), used with its default hash and a 64-bit key (HASH_FIND, HASH_ADD,
 * HASH_ITER), one malloc'ed entry per key. The sequence THREE is read from standard input, each
 * letter converted once to a code 0-3; the key of every k-mer is recomputed at each position by a
 * loop of k (key * 4 + code, 64 bits). Prints the frequencies of the 1-mers and 2-mers, then for
 * each of 5 motifs its count and the number of keys of its table.
 * Not verified: written without uthash on the machine of its author. */
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>
#include <uthash.h>

typedef struct { uint64_t key; uint32_t count; UT_hash_handle hh; } Item;

static uint8_t code(unsigned char c) {
    switch (c) {
    case 'A': case 'a': return 0;
    case 'C': case 'c': return 1;
    case 'G': case 'g': return 2;
    case 'T': case 't': return 3;
    }
    fprintf(stderr, "not a nucleotide: %c\n", c);
    exit(1);
}

/* The number of k-mers of a sequence of len codes. */
static size_t positions(size_t len, int k) {
    return len >= (size_t)k ? len - k + 1 : 0;
}

/* BENCH_CPU when it holds a positive number, else the number of logical processors. */
static int threads(void) {
    const char *e = getenv("BENCH_CPU");
    int t = e ? atoi(e) : 0;
    long n = sysconf(_SC_NPROCESSORS_ONLN);
    return t > 0 ? t : n > 0 ? (int)n : 1;
}

/* One block of positions, counted by one thread into its own table. */
typedef struct { const uint8_t *seq; int k; size_t first, last; Item *table; } Job;

static void *run(void *arg) {
    Job *job = arg;
    job->table = NULL;
    for (size_t i = job->first; i < job->last; i++) {
        uint64_t key = 0;
        for (int j = 0; j < job->k; j++) key = key * 4 + job->seq[i + j];
        Item *item;
        HASH_FIND(hh, job->table, &key, sizeof key, item);
        if (item == NULL) {
            item = malloc(sizeof *item);
            item->key = key;
            item->count = 0;
            HASH_ADD(hh, job->table, key, sizeof item->key, item);
        }
        item->count++;
    }
    return NULL;
}

static Item *table_of(const uint8_t *seq, size_t len, int k, int nt) {
    size_t p = positions(len, k);
    pthread_t th[nt];
    Job *jobs = malloc(nt * sizeof *jobs);
    for (int t = 0; t < nt; t++) {
        jobs[t] = (Job){seq, k, p * t / nt, p * (t + 1) / nt, NULL};
        if (pthread_create(&th[t], NULL, run, &jobs[t]) != 0) {
            perror("pthread_create");
            exit(1);
        }
    }
    for (int t = 0; t < nt; t++) pthread_join(th[t], NULL);
    Item *table = jobs[0].table;
    for (int t = 1; t < nt; t++) {
        Item *item, *tmp, *found;
        HASH_ITER(hh, jobs[t].table, item, tmp) {
            HASH_DEL(jobs[t].table, item);
            HASH_FIND(hh, table, &item->key, sizeof item->key, found);
            if (found != NULL) {
                found->count += item->count;
                free(item);
            } else {
                HASH_ADD(hh, table, key, sizeof item->key, item);
            }
        }
    }
    free(jobs);
    return table;
}

static void table_free(Item **table) {
    Item *item, *tmp;
    HASH_ITER(hh, *table, item, tmp) {
        HASH_DEL(*table, item);
        free(item);
    }
}

typedef struct { uint64_t key; uint32_t count; } Entry;

/* By count, decreasing, then by key, increasing (the alphabetical order of the k-mers). */
static int by_count(const void *a, const void *b) {
    const Entry *x = a, *y = b;
    if (x->count != y->count) return x->count < y->count ? 1 : -1;
    return (x->key > y->key) - (x->key < y->key);
}

static void frequencies(const uint8_t *seq, size_t len, int k, int nt) {
    Item *table = table_of(seq, len, k, nt), *item, *tmp;
    Entry *e = malloc(HASH_COUNT(table) * sizeof *e);
    size_t n = 0;
    HASH_ITER(hh, table, item, tmp) e[n++] = (Entry){item->key, item->count};
    qsort(e, n, sizeof *e, by_count);
    double total = (double)positions(len, k);
    for (size_t i = 0; i < n; i++) {
        char text[32];
        for (int j = 0; j < k; j++) text[j] = "ACGT"[(e[i].key >> (2 * (k - 1 - j))) & 3];
        text[k] = 0;
        printf("%s %.3f\n", text, 100.0 * e[i].count / total);
    }
    printf("\n");
    free(e);
    table_free(&table);
}

static void occurrences(const uint8_t *seq, size_t len, const char *motif, int nt) {
    int k = (int)strlen(motif);
    Item *table = table_of(seq, len, k, nt), *item;
    uint64_t key = 0;
    for (int j = 0; j < k; j++) key = key * 4 + code((unsigned char)motif[j]);
    HASH_FIND(hh, table, &key, sizeof key, item);
    printf("%u\t%s\t%u\n", item ? item->count : 0, motif, HASH_COUNT(table));
    table_free(&table);
}

/* The lines after the one that starts with ">THREE", up to the next '>' line, as codes 0-3. */
static uint8_t *read_sequence(size_t *len) {
    size_t size = 0, cap = 1 << 16;
    char *in = malloc(cap);
    for (size_t n; (n = fread(in + size, 1, cap - size, stdin)) > 0;) {
        size += n;
        if (size == cap) in = realloc(in, cap *= 2);
    }
    if (ferror(stdin)) {
        perror("stdin");
        exit(1);
    }
    uint8_t *seq = malloc(size + 1);
    size_t n = 0;
    int inside = 0;
    for (size_t pos = 0; pos < size;) {
        char *nl = memchr(in + pos, '\n', size - pos);
        size_t end = nl ? (size_t)(nl - in) : size;
        if (in[pos] == '>') {
            if (inside) break;
            inside = end - pos >= 6 && memcmp(in + pos, ">THREE", 6) == 0;
        } else if (inside) {
            for (size_t i = pos; i < end; i++) seq[n++] = code((unsigned char)in[i]);
        }
        pos = end + 1;
    }
    free(in);
    *len = n;
    return seq;
}

int main(void) {
    static const char *const motifs[] = {"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"};
    int nt = threads();
    size_t len;
    uint8_t *seq = read_sequence(&len);
    frequencies(seq, len, 1, nt);
    frequencies(seq, len, 2, nt);
    for (int m = 0; m < 5; m++) occurrences(seq, len, motifs[m], nt);
    free(seq);
    return fflush(stdout) != 0;
}
