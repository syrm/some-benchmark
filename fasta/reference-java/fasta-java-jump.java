/*
 * Benchmarks Game fasta, multithreaded without any sequential section: a port to Java of the Rust
 * program reference-rust/fasta-rust-jump (itself a port of the Tenor program src-threads-jump),
 * same algorithm (not a Benchmarks Game program).
 *
 * The random sequences are cut into blocks of 16384 lines and each block computes the generator
 * state at its start by an exact jump-ahead (the generator is an affine map modulo IM, so n steps
 * are one affine map, composed by squaring). Inside a block: 12-lane LCG with the 12-step jump and
 * a selection table (one load per nucleotide). Worker threads (BENCH_CPU, else the available
 * processors) take the blocks in turn; only the output is ordered: a block is written after the
 * previous one, and its writer wakes only the worker of the next block.
 */
import java.io.FileDescriptor;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.concurrent.locks.LockSupport;

public final class FastaJump {
    static final int IM = 139968, IA = 3877, IC = 29573;
    // Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^31 before the %).
    static final int A12 = 2449, C12 = 133476;
    // Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
    static final long INV_IA = 80941;
    static final int LINE = 60, BLOCK_LINES = 16384, BLOCK = BLOCK_LINES * LINE, REPEAT_TILES = 16;

    static final String ALU =
        "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG"
        + "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA"
        + "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT"
        + "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA"
        + "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG"
        + "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC"
        + "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

    /** Standard output, unbuffered (the blocks are large). */
    static final FileOutputStream OUT = new FileOutputStream(FileDescriptor.out);

    /** Previous LCG state: inverse of s -> (s * IA + IC) % IM. */
    static int prevSeed(int s) {
        return (int) ((s + (long) (IM - IC)) * INV_IA % IM);
    }

    /** The generator state n steps after s: the affine map s -> (IA * s + IC) % IM applied n times. */
    static int jump(int s, long n) {
        long a = 1, c = 0, ba = IA, bc = IC;
        for (; n > 0; n >>= 1) {
            if ((n & 1) == 1) {
                a = ba * a % IM;
                c = (ba * c + bc) % IM;
            }
            bc = (ba * bc + bc) % IM;
            ba = ba * ba % IM;
        }
        return (int) ((a * s + c) % IM);
    }

    /** Nucleotide selected for each generator output r: the first symbol whose cumulative probability exceeds r / IM (the last symbol if none does). */
    static byte[] selectionTable(String symbols, double[] probabilities) {
        byte[] table = new byte[IM];
        double sum = probabilities[0];
        int j = 0;
        for (int i = 0; i < IM; i++) {
            double r = (double) i / IM;
            while (j + 1 < symbols.length() && r >= sum) sum += probabilities[++j];
            table[i] = (byte) symbols.charAt(j);
        }
        return table;
    }

    /** The ALU sequence repeated over count nucleotides, in lines of 60. */
    static void repeat(String header, long count) throws IOException {
        OUT.write(header.getBytes(StandardCharsets.US_ASCII));
        int len = ALU.length(), periodBytes = len * (LINE + 1);
        byte[] tiled = new byte[periodBytes * REPEAT_TILES];
        int p = 0;
        for (int line = 0; line < len; line++) {
            for (int c = 0; c < LINE; c++) tiled[p++] = (byte) ALU.charAt((line * LINE + c) % len);
            tiled[p++] = '\n';
        }
        for (int t = 1; t < REPEAT_TILES; t++) System.arraycopy(tiled, 0, tiled, t * periodBytes, periodBytes);
        long periods = count / ((long) len * LINE);
        for (long i = 0; i < periods / REPEAT_TILES; i++) OUT.write(tiled);
        OUT.write(tiled, 0, (int) (periods % REPEAT_TILES) * periodBytes);
        int rest = (int) (count - periods * len * LINE);
        OUT.write(tiled, 0, rest + rest / LINE);
        if (rest % LINE != 0) OUT.write('\n');
    }

    /** Fills lines of 60 nucleotides (each followed by its newline, already in place) that follow state s: 12 independent lanes, each advanced by the 12-step jump. */
    static void fillLines(byte[] buffer, int lines, int s, byte[] table) {
        int[] lanes = new int[12];
        lanes[11] = s;
        for (int j = 10; j >= 0; j--) lanes[j] = prevSeed(lanes[j + 1]);
        for (int l = 0, base = 0; l < lines; l++, base += LINE + 1) {
            for (int g = 0; g < LINE; g += 12) {
                for (int k = 0; k < 12; k++) {
                    int v = (lanes[k] * A12 + C12) % IM;
                    lanes[k] = v;
                    buffer[base + g + k] = table[v];
                }
            }
        }
    }

    /** One random sequence, shared by its workers. */
    static final class Sequence {
        final int seed, workers;
        final long count;
        final int blocks;
        final byte[] table;
        final Thread[] threads;
        volatile int next; // block whose turn it is to be written

        Sequence(int seed, long count, int blocks, byte[] table, int workers) {
            this.seed = seed;
            this.count = count;
            this.blocks = blocks;
            this.table = table;
            this.workers = workers;
            this.threads = new Thread[workers];
        }

        void work(int first) {
            byte[] buffer = new byte[BLOCK_LINES * (LINE + 1)];
            for (int l = 0; l < BLOCK_LINES; l++) buffer[l * (LINE + 1) + LINE] = '\n';
            try {
                for (int b = first; b < blocks; b += workers) {
                    long start = (long) b * BLOCK;
                    int len = (int) Math.min(count - start, BLOCK);
                    int s = jump(seed, start);
                    int lines = len / LINE, bytes = lines * (LINE + 1), rem = len - lines * LINE;
                    fillLines(buffer, lines, s, table);
                    if (rem > 0) {
                        // Last block only: the final partial line, one step at a time.
                        int t = jump(s, (long) lines * LINE);
                        for (int i = 0; i < rem; i++) {
                            t = (t * IA + IC) % IM;
                            buffer[bytes + i] = table[t];
                        }
                        buffer[bytes + rem] = '\n';
                        bytes += rem + 1;
                    }
                    while (next != b) LockSupport.park(this);
                    // Only the worker of block b gets here while next == b.
                    OUT.write(buffer, 0, bytes);
                    next = b + 1;
                    LockSupport.unpark(threads[(b + 1) % workers]);
                }
            } catch (IOException e) {
                System.exit(1);
            }
        }
    }

    /** Writes count nucleotides drawn from table, after generator state seed, with threads workers. */
    static void random(String header, int seed, long count, byte[] table, int threads) throws Exception {
        OUT.write(header.getBytes(StandardCharsets.US_ASCII));
        int blocks = (int) ((count + BLOCK - 1) / BLOCK);
        int n = Math.min(threads, blocks);
        if (n == 0) return;
        Sequence q = new Sequence(seed, count, blocks, table, n);
        for (int i = 0; i < n; i++) {
            int first = i;
            q.threads[i] = new Thread(() -> q.work(first));
        }
        for (Thread t : q.threads) t.start();
        for (Thread t : q.threads) t.join();
    }

    /** BENCH_CPU (benchmark harness) when it holds a positive number, else the available processors. */
    static int benchCpu() {
        try {
            int n = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (n > 0) return n;
        } catch (NumberFormatException e) {
            // not set
        }
        return Runtime.getRuntime().availableProcessors();
    }

    public static void main(String[] args) throws Exception {
        long n = args.length > 0 ? Long.parseLong(args[0]) : 1000;
        int threads = benchCpu();
        repeat(">ONE Homo sapiens alu\n", n * 2);
        byte[] iub = selectionTable("acgtBDHKMNRSVWY",
            new double[] {0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02});
        int seed = 42;
        random(">TWO IUB ambiguity codes\n", seed, n * 3, iub, threads);
        seed = jump(seed, n * 3);
        byte[] homo = selectionTable("acgt", new double[] {0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008});
        random(">THREE Homo sapiens frequency\n", seed, n * 5, homo, threads);
    }
}
