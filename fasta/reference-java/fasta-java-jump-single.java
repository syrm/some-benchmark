/*
 * Benchmarks Game fasta, single thread: a port to Java of the Tenor program examples/fasta/src,
 * same algorithm (not a Benchmarks Game program): 12-lane LCG with the exact 12-step jump-ahead (5
 * steps of the 12 lanes per line of 60), a selection table (one load per nucleotide) and output
 * buffers of 4096 lines. The multithreaded version is fasta-java-jump.java.
 */
import java.io.FileDescriptor;
import java.io.FileOutputStream;
import java.io.IOException;
import java.nio.charset.StandardCharsets;

public final class FastaJumpSingle {
    static final int IM = 139968, IA = 3877, IC = 29573;
    // Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^31 before the %).
    static final int A12 = 2449, C12 = 133476;
    // Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
    static final long INV_IA = 80941;
    static final int LINE = 60, BUFFER_LINES = 4096, REPEAT_TILES = 16;

    static final String ALU =
        "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG"
        + "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA"
        + "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT"
        + "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA"
        + "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG"
        + "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC"
        + "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

    /** Standard output, unbuffered (the program writes buffers of 4096 lines). */
    static final FileOutputStream OUT = new FileOutputStream(FileDescriptor.out);
    static final byte[] BUFFER = new byte[BUFFER_LINES * (LINE + 1)];

    /** Previous LCG state: inverse of s -> (s * IA + IC) % IM. */
    static int prevSeed(int s) {
        return (int) ((s + (long) (IM - IC)) * INV_IA % IM);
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

    /** count nucleotides drawn from table after generator state seed, in lines of 60; returns the state after the last one. */
    static int random(String header, int seed, long count, byte[] table) throws IOException {
        OUT.write(header.getBytes(StandardCharsets.US_ASCII));
        byte[] buffer = BUFFER;
        for (int l = 0; l < BUFFER_LINES; l++) buffer[l * (LINE + 1) + LINE] = '\n';
        int s = seed;
        long fullLines = count / LINE;
        if (fullLines > 0) {
            int[] lanes = new int[12];
            lanes[11] = s;
            for (int j = 10; j >= 0; j--) lanes[j] = prevSeed(lanes[j + 1]);
            for (long done = 0; done < fullLines; ) {
                int batch = (int) Math.min(fullLines - done, BUFFER_LINES);
                for (int l = 0, base = 0; l < batch; l++, base += LINE + 1) {
                    for (int g = 0; g < LINE; g += 12) {
                        for (int k = 0; k < 12; k++) {
                            int v = (lanes[k] * A12 + C12) % IM;
                            lanes[k] = v;
                            buffer[base + g + k] = table[v];
                        }
                    }
                }
                OUT.write(buffer, 0, batch * (LINE + 1));
                done += batch;
            }
            s = lanes[11];
        }
        int rem = (int) (count - fullLines * LINE);
        if (rem > 0) {
            for (int i = 0; i < rem; i++) {
                s = (s * IA + IC) % IM;
                buffer[i] = table[s];
            }
            buffer[rem] = '\n';
            OUT.write(buffer, 0, rem + 1);
        }
        return s;
    }

    public static void main(String[] args) throws IOException {
        long n = args.length > 0 ? Long.parseLong(args[0]) : 1000;
        repeat(">ONE Homo sapiens alu\n", n * 2);
        byte[] iub = selectionTable("acgtBDHKMNRSVWY",
            new double[] {0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02});
        int seed = random(">TWO IUB ambiguity codes\n", 42, n * 3, iub);
        byte[] homo = selectionTable("acgt", new double[] {0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008});
        random(">THREE Homo sapiens frequency\n", seed, n * 5, homo);
    }
}
