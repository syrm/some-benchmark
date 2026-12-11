/* Benchmarks Game fasta, single thread: a port to C of the Tenor program src/Fasta.tenor, same
 * algorithm (not a Benchmarks Game program): 12-lane LCG with the exact 12-step jump-ahead (5
 * steps of the 12 lanes per line of 60), a selection table (one load per nucleotide) and output
 * buffers of 4096 lines. The multithreaded version is fasta-clang-jump.c. */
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
#define BUFFER_LINES 4096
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

/* count nucleotides drawn from table after generator state *seed, in lines of 60; *seed becomes
 * the state after the last one. */
static void random_sequence(const char *header, uint32_t *seed, size_t count, const uint8_t *table) {
    write_all(header, strlen(header));
    static uint8_t buffer[BUFFER_LINES * (LINE + 1)];
    for (size_t l = 0; l < BUFFER_LINES; l++) buffer[l * (LINE + 1) + LINE] = '\n';
    uint32_t s = *seed;
    size_t full_lines = count / LINE;
    if (full_lines > 0) {
        uint32_t lanes[12];
        lanes[11] = s;
        for (int j = 10; j >= 0; j--) lanes[j] = prev_seed(lanes[j + 1]);
        for (size_t done = 0; done < full_lines;) {
            size_t batch = full_lines - done < BUFFER_LINES ? full_lines - done : BUFFER_LINES;
            for (size_t l = 0; l < batch; l++) {
                uint8_t *out = buffer + l * (LINE + 1);
                for (int g = 0; g < LINE; g += 12)
                    for (int k = 0; k < 12; k++) {
                        lanes[k] = (lanes[k] * A12 + C12) % IM;
                        out[g + k] = table[lanes[k]];
                    }
            }
            write_all(buffer, batch * (LINE + 1));
            done += batch;
        }
        s = lanes[11];
    }
    size_t rem = count - full_lines * LINE;
    if (rem > 0) {
        for (size_t i = 0; i < rem; i++) {
            s = (s * IA + IC) % IM;
            buffer[i] = table[s];
        }
        buffer[rem] = '\n';
        write_all(buffer, rem + 1);
    }
    *seed = s;
}

int main(int argc, char **argv) {
    size_t n = argc > 1 ? (size_t) atoll(argv[1]) : 1000;
    repeat(">ONE Homo sapiens alu\n", n * 2);
    static const double iub_p[] = {0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02,
                                   0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02};
    static const double homo_p[] = {0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008};
    uint8_t *iub = selection_table("acgtBDHKMNRSVWY", iub_p);
    uint8_t *homo = selection_table("acgt", homo_p);
    uint32_t seed = 42;
    random_sequence(">TWO IUB ambiguity codes\n", &seed, n * 3, iub);
    random_sequence(">THREE Homo sapiens frequency\n", &seed, n * 5, homo);
    free(iub);
    free(homo);
    return 0;
}
