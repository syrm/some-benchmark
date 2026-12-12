// Optimized table (see algos/OPT.md): the two corpora are generated first, in order (one
// generator), then the four (corpus, level) round trips, each with contexts and buffers of its own,
// are run by a fixed pool of BENCH_CPU threads (ExecutorService); the lines are printed in the
// order of the single-thread program.
import java.lang.foreign.Arena;
import java.lang.foreign.FunctionDescriptor;
import java.lang.foreign.Linker;
import java.lang.foreign.MemorySegment;
import java.lang.foreign.SymbolLookup;
import java.lang.foreign.ValueLayout;
import java.lang.invoke.MethodHandle;
import java.nio.charset.StandardCharsets;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

/**
 * zstd, single-threaded, the plain algorithm of the single-thread table (see single/README.md): the
 * same corpora and work as single/c/main.c, with the reference implementation libzstd called through
 * the standard foreign function interface of Java (java.lang.foreign): Java has no Zstandard codec in
 * its standard library. Contexts reused, one frame per corpus with its content size and checksum.
 * Arguments: corpus size in MiB (default 8), number of timed runs (default 10). Standard output:
 * corpus checksums and round trip checks; standard error: sizes, ratios and best throughputs.
 */
public class ZstdBench {
    static long state = 0x9E3779B97F4A7C15L;

    /** Next 31 random bits (64-bit LCG of Knuth's MMIX, high bits). */
    static long next() {
        state = state * 6364136223846793005L + 1442695040888963407L;
        return state >>> 33;
    }

    static final String[] WORDS = {"the", "of", "and", "to", "in", "a", "is", "that", "for", "it", "as", "was", "with", "be", "by",
            "on", "not", "he", "this", "are", "or", "his", "from", "at", "which", "but", "have", "an", "had", "they", "you", "were",
            "their", "one", "all", "we", "can", "her", "has", "there", "been", "if", "more", "when", "will", "would", "who", "so", "no",
            "compression", "stream", "window", "literal", "sequence", "offset", "entropy", "table", "state", "decoder", "encoder",
            "frame", "block", "Huffman", "checksum"};

    /** Text-like corpus: sentences of 4 to 19 skewed words, some numbers, lines of at most 72 columns. */
    static byte[] text(int size) {
        byte[] out = new byte[size];
        byte[][] words = new byte[WORDS.length][];
        for (int i = 0; i < WORDS.length; i++) words[i] = WORDS[i].getBytes(StandardCharsets.UTF_8);
        int p = 0;
        long column = 0;
        long left = 0;
        boolean capital = true;
        byte[] digits = new byte[12];
        while (p < size) {
            if (left == 0) {
                left = 4 + next() % 16;
                capital = true;
            }
            long r = next();
            byte[] w = words[(int) (((r & 63) * ((r >> 6) & 63)) >> 6)];
            int n = w.length;
            if ((r >> 12) % 16 == 0) {
                // A number instead of a word.
                long v = (r >> 16) % 100000;
                n = 0;
                while (true) {
                    digits[n++] = (byte) (48 + v % 10);
                    v = v / 10;
                    if (v == 0) break;
                }
                for (int i = 0; i < n / 2; i++) {
                    byte t = digits[i];
                    digits[i] = digits[n - 1 - i];
                    digits[n - 1 - i] = t;
                }
                w = digits;
            }
            for (int i = 0; i < n && p < size; i++) {
                int c = w[i] & 0xFF;
                if (i == 0 && capital && c >= 97) c -= 32;
                out[p++] = (byte) c;
            }
            capital = false;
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

    static final String[] TAGS = {"alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta", "iota", "kappa", "lambda",
            "mu", "nu", "xi", "omicron", "pi"};

    static void put(byte[] b, int p, long v, int n) {
        for (int i = 0; i < n; i++) b[p + i] = (byte) (v >>> (8 * i));
    }

    /** Binary-like corpus: 32-byte little-endian records (size rounded down to whole records, then zero bytes). */
    static byte[] binary(int size) {
        byte[] out = new byte[size];
        long time = 1700000000L;
        long value = 1L << 31;
        int records = size / 32;
        for (int i = 0; i < records; i++) {
            int p = i * 32;
            long r = next();
            time += r % 1000;
            value += (r >> 10) % 201 - 100;
            put(out, p, i, 4);
            put(out, p + 4, time, 4);
            put(out, p + 8, value, 4);
            put(out, p + 12, ((r >> 18) % 8) * 257, 2);
            put(out, p + 14, 1L << ((r >> 21) % 4), 2);
            byte[] tag = TAGS[(int) ((r >> 23) % 16)].getBytes(StandardCharsets.UTF_8);
            for (int k = 0; k < tag.length && k < 8; k++) out[p + 16 + k] = tag[k];
            if ((r >> 27) % 2 == 0) {
                put(out, p + 24, next(), 4);
                put(out, p + 28, next(), 4);
            }
        }
        return out;
    }

    static long fnv(byte[] b) {
        long h = 0xCBF29CE484222325L;
        for (byte x : b) h = (h ^ (x & 0xFF)) * 0x100000001B3L;
        return h;
    }

    static final Linker LINKER = Linker.nativeLinker();
    static final SymbolLookup ZSTD = SymbolLookup.libraryLookup("libzstd.so.1", Arena.global());
    static final ValueLayout.OfLong SIZE = ValueLayout.JAVA_LONG;
    static final ValueLayout ADDR = ValueLayout.ADDRESS;

    static MethodHandle function(String name, FunctionDescriptor d) {
        return LINKER.downcallHandle(ZSTD.find(name).orElseThrow(), d);
    }

    static final MethodHandle COMPRESS_BOUND = function("ZSTD_compressBound", FunctionDescriptor.of(SIZE, SIZE));
    static final MethodHandle CREATE_CCTX = function("ZSTD_createCCtx", FunctionDescriptor.of(ADDR));
    static final MethodHandle FREE_CCTX = function("ZSTD_freeCCtx", FunctionDescriptor.of(SIZE, ADDR));
    static final MethodHandle SET_PARAMETER = function("ZSTD_CCtx_setParameter",
            FunctionDescriptor.of(SIZE, ADDR, ValueLayout.JAVA_INT, ValueLayout.JAVA_INT));
    static final MethodHandle COMPRESS2 = function("ZSTD_compress2", FunctionDescriptor.of(SIZE, ADDR, ADDR, SIZE, ADDR, SIZE));
    static final MethodHandle CREATE_DCTX = function("ZSTD_createDCtx", FunctionDescriptor.of(ADDR));
    static final MethodHandle FREE_DCTX = function("ZSTD_freeDCtx", FunctionDescriptor.of(SIZE, ADDR));
    static final MethodHandle DECOMPRESS_DCTX = function("ZSTD_decompressDCtx", FunctionDescriptor.of(SIZE, ADDR, ADDR, SIZE, ADDR, SIZE));
    static final MethodHandle IS_ERROR = function("ZSTD_isError", FunctionDescriptor.of(ValueLayout.JAVA_INT, SIZE));
    static final int COMPRESSION_LEVEL = 100;
    static final int CHECKSUM_FLAG = 201;

    static boolean run(String name, byte[] bytes, int level, int runs) throws Throwable {
        long size = bytes.length;
        try (Arena arena = Arena.ofConfined()) {
            MemorySegment data = arena.allocate(size);
            MemorySegment.copy(bytes, 0, data, ValueLayout.JAVA_BYTE, 0, bytes.length);
            MemorySegment back = arena.allocate(size);
            long cap = (long) COMPRESS_BOUND.invokeExact(size);
            MemorySegment z = arena.allocate(cap);
            MemorySegment d = (MemorySegment) CREATE_DCTX.invokeExact();
            MemorySegment c = (MemorySegment) CREATE_CCTX.invokeExact();
            long unused = (long) SET_PARAMETER.invokeExact(c, COMPRESSION_LEVEL, level);
            unused = (long) SET_PARAMETER.invokeExact(c, CHECKSUM_FLAG, 1);
            long zn = (long) COMPRESS2.invokeExact(c, z, cap, data, size);
            long bestC = Long.MAX_VALUE, bestD = Long.MAX_VALUE;
            for (int k = 0; k < runs; k++) {
                long t0 = System.nanoTime();
                zn = (long) COMPRESS2.invokeExact(c, z, cap, data, size);
                bestC = Math.min(bestC, System.nanoTime() - t0);
            }
            if ((int) IS_ERROR.invokeExact(zn) != 0) throw new IllegalStateException("compression failed");
            long n = (long) DECOMPRESS_DCTX.invokeExact(d, back, size, z, zn);
            for (int k = 0; k < runs; k++) {
                long t0 = System.nanoTime();
                n = (long) DECOMPRESS_DCTX.invokeExact(d, back, size, z, zn);
                bestD = Math.min(bestD, System.nanoTime() - t0);
            }
            boolean ok = n == size && data.mismatch(back) == -1;
            System.err.printf(Locale.ROOT, "java %s level %d: %d -> %d bytes, ratio %.3f, compress %.1f MB/s, decompress %.1f MB/s%n",
                    name, level, size, zn, (double) size / zn, size * 1000.0 / bestC, size * 1000.0 / bestD);
            unused = (long) FREE_CCTX.invokeExact(c);
            unused = (long) FREE_DCTX.invokeExact(d);
            return ok;
        }
    }

    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
        }
        return Runtime.getRuntime().availableProcessors();
    }

    public static void main(String[] args) throws Throwable {
        int mib = args.length > 0 ? Integer.parseInt(args[0]) : 8;
        int runs = args.length > 1 ? Integer.parseInt(args[1]) : 10;
        int size = mib * 1048576;
        byte[] t = text(size);
        byte[] b = binary(size);
        String[] names = {"text", "binary"};
        byte[][] corpora = {t, b};
        ExecutorService pool = Executors.newFixedThreadPool(threads());
        List<Future<Boolean>> ok = new ArrayList<>();
        for (int j = 0; j < 4; j++) {
            int job = j;
            ok.add(pool.submit(() -> {
                try {
                    return run(names[job / 2], corpora[job / 2], 1 + 2 * (job % 2), runs);
                } catch (Throwable e) {
                    throw new Exception(e);
                }
            }));
        }
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < 2; i++) {
            out.append(String.format("%s: %d bytes, fnv %016x%n", names[i], corpora[i].length, fnv(corpora[i])));
            for (int l = 0; l < 2; l++) {
                out.append(String.format("  level %d: round trip %s%n", 1 + 2 * l, ok.get(2 * i + l).get() ? "ok" : "FAILED"));
            }
        }
        pool.shutdown();
        System.out.print(out);
        System.out.flush();
    }
}
