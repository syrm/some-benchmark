/* k-nucleotide, multithreaded, the plain algorithm of the multi-thread table (see
 * multi/README.md): the single-thread algorithm, whose count of each length k is split into
 * BENCH_CPU contiguous runs of positions, one thread per run (created then joined for every k),
 * each counting into its own hash table; the main thread then adds the tables together.
 * C has no standard hash table: Table below is a plain open-addressing table (linear probing,
 * doubled when half full). */
#include <ctype.h>
#include <pthread.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

typedef struct { uint64_t key; uint32_t count; } Entry;
typedef struct { Entry *slots; size_t mask, size; } Table;   /* count 0: empty slot */

static void table_init(Table *t) {
    t->mask = 15;
    t->size = 0;
    t->slots = calloc(t->mask + 1, sizeof(Entry));
}

static size_t slot_of(const Table *t, uint64_t key) {
    size_t i = (size_t)((key * 0x9E3779B97F4A7C15ull) >> 32) & t->mask;
    while (t->slots[i].count != 0 && t->slots[i].key != key) i = (i + 1) & t->mask;
    return i;
}

static void table_add(Table *t, uint64_t key, uint32_t n) {
    size_t i = slot_of(t, key);
    if (t->slots[i].count == 0) {
        if (2 * (t->size + 1) > t->mask + 1) {
            Entry *old = t->slots;
            size_t old_n = t->mask + 1;
            t->mask = 2 * old_n - 1;
            t->slots = calloc(t->mask + 1, sizeof(Entry));
            for (size_t j = 0; j < old_n; j++)
                if (old[j].count != 0) t->slots[slot_of(t, old[j].key)] = old[j];
            free(old);
            i = slot_of(t, key);
        }
        t->slots[i].key = key;
        t->size++;
    }
    t->slots[i].count += n;
}

static uint32_t table_get(const Table *t, uint64_t key) { return t->slots[slot_of(t, key)].count; }

static int code[256];

static void count(const unsigned char *seq, int k, size_t first, size_t last, Table *t) {
    for (size_t i = first; i < last; i++) {
        uint64_t key = 0;
        for (int j = 0; j < k; j++) key = key * 4 + (uint64_t)code[seq[i + j]];
        table_add(t, key, 1);
    }
}

typedef struct { const unsigned char *seq; int k; size_t first, last; Table table; } Job;

static void *run(void *arg) {
    Job *job = arg;
    table_init(&job->table);
    count(job->seq, job->k, job->first, job->last, &job->table);
    return NULL;
}

static int threads(void) {
    const char *e = getenv("BENCH_CPU");
    int t = e ? atoi(e) : 0;
    return t > 0 ? t : (int)sysconf(_SC_NPROCESSORS_ONLN);
}

static void table_of(const unsigned char *seq, size_t len, int k, Table *t) {
    size_t positions = len >= (size_t)k ? len - k + 1 : 0;
    int nt = threads();
    pthread_t th[nt];
    Job *jobs = malloc(nt * sizeof(Job));
    for (int i = 0; i < nt; i++) {
        jobs[i] = (Job){seq, k, positions * i / nt, positions * (i + 1) / nt, {0}};
        pthread_create(&th[i], NULL, run, &jobs[i]);
    }
    for (int i = 0; i < nt; i++) pthread_join(th[i], NULL);
    *t = jobs[0].table;
    for (int i = 1; i < nt; i++) {
        for (size_t j = 0; j <= jobs[i].table.mask; j++)
            if (jobs[i].table.slots[j].count != 0) table_add(t, jobs[i].table.slots[j].key, jobs[i].table.slots[j].count);
        free(jobs[i].table.slots);
    }
    free(jobs);
}

static int by_count(const void *a, const void *b) {
    const Entry *x = a, *y = b;
    if (x->count != y->count) return x->count < y->count ? 1 : -1;
    return x->key < y->key ? -1 : x->key > y->key;
}

static void frequencies(const unsigned char *seq, size_t len, int k) {
    Table t;
    table_of(seq, len, k, &t);
    Entry *e = malloc(t.size * sizeof(Entry));
    size_t n = 0;
    for (size_t i = 0; i <= t.mask; i++)
        if (t.slots[i].count != 0) e[n++] = t.slots[i];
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
    free(t.slots);
}

static void occurrences(const unsigned char *seq, size_t len, const char *motif) {
    int k = (int)strlen(motif);
    Table t;
    table_of(seq, len, k, &t);
    uint64_t key = 0;
    for (int j = 0; j < k; j++) key = key * 4 + (uint64_t)code[(unsigned char)motif[j]];
    printf("%u\t%s\n", table_get(&t, key), motif);
    free(t.slots);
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
