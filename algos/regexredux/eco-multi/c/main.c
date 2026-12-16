/* regexredux, écosystème, eco-multi (SPEC.md, annex A.11), with the POSIX regular expressions of
 * the C library (regex.h, extended syntax, default options), each pattern compiled where it is
 * used, and REG_STARTEND with the end of the text on every regexec: the eco-single algorithm,
 * whose ten tasks (task 0: the five IUB replacements one after the other; tasks 1 to 9: the nine
 * variant counts) are split into T = BENCH_CPU (default: the logical processors) static
 * contiguous blocks, tasks 10*t/T to 10*(t+1)/T - 1 on thread t (pthread_create, then
 * pthread_join). Reading and cleaning the input (">[^\n]*\n|\n" replaced by nothing: the POSIX
 * "." matches a newline), and the output, stay on the main thread. */
#include <pthread.h>
#include <regex.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static const char *const VARIANTS[9] = {
    "agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
    "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
    "agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct"};
static const char *const IUB[5][2] = {
    {"tHa[Nt]", "<4>"}, {"aND|caN|Ha[DS]|WaS", "<3>"}, {"a[NSt]|BY", "<2>"},
    {"<[^>]*>", "|"}, {"\\|[^|][^|]*\\|", "-"}};

typedef struct { char *data; size_t len, cap; } Text;

/* Room for n more bytes at the end of t. */
static void reserve(Text *t, size_t n) {
    if (t->len + n <= t->cap) return;
    t->cap = t->len + n > 2 * t->cap ? t->len + n : 2 * t->cap;
    if (!(t->data = realloc(t->data, t->cap))) {
        fputs("out of memory\n", stderr);
        exit(1);
    }
}

static void append(Text *t, const char *s, size_t n) {
    reserve(t, n);
    memcpy(t->data + t->len, s, n);
    t->len += n;
}

static void compile(regex_t *re, const char *pattern) {
    if (regcomp(re, pattern, REG_EXTENDED) != 0) {
        fprintf(stderr, "bad pattern: %s\n", pattern);
        exit(1);
    }
}

/* The first match of re in t from pos on. REG_STARTEND bounds the text: without it, regexec
 * would measure the rest of the text (strlen) on every call. */
static int next(const regex_t *re, const Text *t, size_t pos, regmatch_t *m) {
    m->rm_so = (regoff_t)pos;
    m->rm_eo = (regoff_t)t->len;
    return regexec(re, t->data, 1, m, REG_STARTEND) == 0;
}

/* Number of non-overlapping matches of pattern in t, from left to right (no pattern of the annex
 * matches the empty string). */
static size_t count(const char *pattern, const Text *t) {
    regex_t re;
    compile(&re, pattern);
    regmatch_t m;
    size_t n = 0;
    for (size_t pos = 0; next(&re, t, pos, &m); pos = (size_t)m.rm_eo) n++;
    regfree(&re);
    return n;
}

/* t with each non-overlapping match of pattern replaced by r. */
static Text replace(const char *pattern, const char *r, const Text *t) {
    regex_t re;
    compile(&re, pattern);
    regmatch_t m;
    Text out = {0};
    reserve(&out, t->len + 1);
    size_t pos = 0, rlen = strlen(r);
    for (; next(&re, t, pos, &m); pos = (size_t)m.rm_eo) {
        append(&out, t->data + pos, (size_t)m.rm_so - pos);
        append(&out, r, rlen);
    }
    append(&out, t->data + pos, t->len - pos);
    regfree(&re);
    return out;
}

/* Task 0: the length after the five IUB replacements; task i (1 to 9): the matches of variant
 * i - 1. */
static size_t task(int i, const Text *seq) {
    if (i > 0) return count(VARIANTS[i - 1], seq);
    Text s = {0};
    for (int k = 0; k < 5; k++) {
        Text replaced = replace(IUB[k][0], IUB[k][1], k == 0 ? seq : &s);
        free(s.data);
        s = replaced;
    }
    free(s.data);
    return s.len;
}

typedef struct { const Text *seq; size_t *results; int first, last; } Block;

static void *run(void *arg) {
    const Block *b = arg;
    for (int i = b->first; i < b->last; i++) b->results[i] = task(i, b->seq);
    return NULL;
}

/* BENCH_CPU when it holds a positive integer, else the logical processors. */
static int threads(void) {
    const char *e = getenv("BENCH_CPU");
    int t = e ? atoi(e) : 0;
    return t > 0 ? t : (int)sysconf(_SC_NPROCESSORS_ONLN);
}

int main(void) {
    Text input = {0};
    for (size_t n = 1; n > 0; input.len += n) {
        reserve(&input, 1 << 16);
        n = fread(input.data + input.len, 1, input.cap - input.len, stdin);
    }
    Text seq = replace(">[^\n]*\n|\n", "", &input);
    size_t results[10];
    int nt = threads();
    pthread_t th[nt];
    Block blocks[nt];
    for (int t = 0; t < nt; t++) {
        blocks[t] = (Block){&seq, results, 10 * t / nt, 10 * (t + 1) / nt};
        if (pthread_create(&th[t], NULL, run, &blocks[t]) != 0) {
            fputs("pthread_create failed\n", stderr);
            return 1;
        }
    }
    for (int t = 0; t < nt; t++) pthread_join(th[t], NULL);
    for (int i = 1; i < 10; i++) printf("%s %zu\n", VARIANTS[i - 1], results[i]);
    printf("\n%zu\n%zu\n%zu\n", input.len, seq.len, results[0]);
    return 0;
}
