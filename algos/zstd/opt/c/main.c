/* Optimized table (see algos/OPT.md): the two corpora are generated first, in order (one
 * generator), then the four (corpus, level) round trips, each with contexts and buffers of its own,
 * are run by an OpenMP loop of BENCH_CPU threads (schedule dynamic); the lines are printed in the
 * order of the single-thread program. Reference of examples/algos/zstd in C: the same corpora and
 * work as ZstdBench.tenor, with the reference implementation libzstd (contexts reused, one frame
 * per corpus with its content size and checksum, as the Tenor compressor). Arguments: corpus size
 * in MiB (default 8), number of timed runs (default 10). Standard output: corpus checksums and
 * round trip checks (identical to the Tenor program); standard error: sizes, ratios and best
 * throughputs (MB = 10^6 bytes). */
#define ZSTD_STATIC_LINKING_ONLY
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <unistd.h>
#include <zstd.h>

#ifdef _WIN32
#include <windows.h>
static uint64_t now(void) {
    static LARGE_INTEGER f;
    LARGE_INTEGER c;
    if (f.QuadPart == 0) QueryPerformanceFrequency(&f);
    QueryPerformanceCounter(&c);
    return (uint64_t) ((double) c.QuadPart * 1e9 / (double) f.QuadPart);
}
#else
static uint64_t now(void) {
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC, &t);
    return (uint64_t) t.tv_sec * 1000000000u + (uint64_t) t.tv_nsec;
}
#endif

static uint64_t state = 0x9E3779B97F4A7C15ull;

static uint64_t next(void) {
    state = state * 6364136223846793005ull + 1442695040888963407ull;
    return state >> 33;
}

static const char *WORDS[] = {"the", "of", "and", "to", "in", "a", "is", "that", "for", "it", "as", "was", "with", "be", "by",
    "on", "not", "he", "this", "are", "or", "his", "from", "at", "which", "but", "have", "an", "had", "they", "you", "were",
    "their", "one", "all", "we", "can", "her", "has", "there", "been", "if", "more", "when", "will", "would", "who", "so", "no",
    "compression", "stream", "window", "literal", "sequence", "offset", "entropy", "table", "state", "decoder", "encoder",
    "frame", "block", "Huffman", "checksum"};

static uint8_t *text(uint64_t size) {
    uint8_t *out = calloc(size, 1);
    uint64_t p = 0, column = 0, left = 0;
    int capital = 1;
    uint8_t digits[12];
    while (p < size) {
        if (left == 0) {
            left = 4 + next() % 16;
            capital = 1;
        }
        uint64_t r = next();
        const uint8_t *w = (const uint8_t *) WORDS[((r & 63) * ((r >> 6) & 63)) >> 6];
        uint64_t n = strlen((const char *) w);
        if ((r >> 12) % 16 == 0) {
            uint64_t v = (r >> 16) % 100000;
            n = 0;
            do {
                digits[n++] = (uint8_t) (48 + v % 10);
                v /= 10;
            } while (v != 0);
            for (uint64_t i = 0; i < n / 2; i++) {
                uint8_t t = digits[i];
                digits[i] = digits[n - 1 - i];
                digits[n - 1 - i] = t;
            }
            w = digits;
        }
        for (uint64_t i = 0; i < n && p < size; i++) {
            uint8_t c = w[i];
            if (i == 0 && capital && c >= 97) c -= 32;
            out[p++] = c;
        }
        capital = 0;
        column += n;
        left--;
        if (left == 0 && p < size) {
            out[p++] = 46;
            column++;
        }
        if (p < size) {
            if (column >= 72) {
                out[p] = 10;
                column = 0;
            } else {
                out[p] = 32;
                column++;
            }
            p++;
        }
    }
    return out;
}

static const char *TAGS[] = {"alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta", "iota", "kappa", "lambda",
    "mu", "nu", "xi", "omicron", "pi"};

static void put(uint8_t *b, uint64_t p, uint64_t v, uint64_t n) {
    for (uint64_t i = 0; i < n; i++) b[p + i] = (uint8_t) (v >> (8 * i));
}

static uint8_t *binary(uint64_t size) {
    uint8_t *out = calloc(size, 1);
    uint64_t time = 1700000000, value = (uint64_t) 1 << 31, records = size / 32;
    for (uint64_t i = 0; i < records; i++) {
        uint64_t p = i * 32, r = next();
        time += r % 1000;
        value = value + (r >> 10) % 201 - 100;
        put(out, p, i, 4);
        put(out, p + 4, time, 4);
        put(out, p + 8, value, 4);
        put(out, p + 12, ((r >> 18) % 8) * 257, 2);
        put(out, p + 14, (uint64_t) 1 << ((r >> 21) % 4), 2);
        const char *tag = TAGS[(r >> 23) % 16];
        for (uint64_t k = 0; tag[k] != 0 && k < 8; k++) out[p + 16 + k] = (uint8_t) tag[k];
        if ((r >> 27) % 2 == 0) {
            put(out, p + 24, next(), 4);
            put(out, p + 28, next(), 4);
        }
    }
    return out;
}

static uint64_t fnv(const uint8_t *b, uint64_t n) {
    uint64_t h = 0xCBF29CE484222325ull;
    for (uint64_t i = 0; i < n; i++) h = (h ^ b[i]) * 0x100000001B3ull;
    return h;
}

static int run(const char *name, const uint8_t *data, uint64_t size, int level, uint64_t runs) {
    uint8_t *back = malloc(size);
    size_t cap = ZSTD_compressBound(size);
    uint8_t *z = malloc(cap);
    ZSTD_DCtx *d = ZSTD_createDCtx();
    ZSTD_CCtx *c = ZSTD_createCCtx();
    ZSTD_CCtx_setParameter(c, ZSTD_c_compressionLevel, level);
    ZSTD_CCtx_setParameter(c, ZSTD_c_checksumFlag, 1);
    size_t zn = ZSTD_compress2(c, z, cap, data, size);
    uint64_t bestC = UINT64_MAX, bestD = UINT64_MAX;
    for (uint64_t k = 0; k < runs; k++) {
        uint64_t t0 = now();
        zn = ZSTD_compress2(c, z, cap, data, size);
        uint64_t t = now() - t0;
        if (t < bestC) bestC = t;
    }
    if (ZSTD_isError(zn)) {
        fprintf(stderr, "%s\n", ZSTD_getErrorName(zn));
        exit(1);
    }
    size_t n = ZSTD_decompressDCtx(d, back, size, z, zn);
    for (uint64_t k = 0; k < runs; k++) {
        uint64_t t0 = now();
        n = ZSTD_decompressDCtx(d, back, size, z, zn);
        uint64_t t = now() - t0;
        if (t < bestD) bestD = t;
    }
    int ok = n == size && memcmp(back, data, size) == 0;
    fprintf(stderr, "c %s level %d: %llu -> %llu bytes, ratio %.3f, compress %.1f MB/s, decompress %.1f MB/s\n", name, level,
            (unsigned long long) size, (unsigned long long) zn, (double) size / (double) zn, size * 1000.0 / (double) bestC,
            size * 1000.0 / (double) bestD);
    ZSTD_freeCCtx(c);
    ZSTD_freeDCtx(d);
    free(z);
    free(back);
    return ok;
}

static int threads(void) {
    const char *e = getenv("BENCH_CPU");
    int t = e ? atoi(e) : 0;
    return t > 0 ? t : (int) sysconf(_SC_NPROCESSORS_ONLN);
}

int main(int argc, char **argv) {
    uint64_t mib = argc > 1 ? strtoull(argv[1], 0, 10) : 8;
    uint64_t runs = argc > 2 ? strtoull(argv[2], 0, 10) : 10;
    uint64_t size = mib * 1048576;
    uint8_t *t = text(size);
    uint8_t *b = binary(size);
    const char *names[2] = {"text", "binary"};
    const uint8_t *corpora[2] = {t, b};
    int ok[4];
    #pragma omp parallel for num_threads(threads()) schedule(dynamic, 1)
    for (int j = 0; j < 4; j++) ok[j] = run(names[j / 2], corpora[j / 2], size, j % 2 ? 3 : 1, runs);
    for (int i = 0; i < 2; i++) {
        printf("%s: %llu bytes, fnv %016llx\n", names[i], (unsigned long long) size, (unsigned long long) fnv(corpora[i], size));
        for (int l = 0; l < 2; l++) printf("  level %d: round trip %s\n", l ? 3 : 1, ok[2 * i + l] ? "ok" : "FAILED");
    }
    free(t);
    free(b);
    return 0;
}
