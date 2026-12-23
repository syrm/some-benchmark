// k-nucleotide, opt table (SPEC.md, section 5.4 and annex A.7): the algorithm and the hash table of
// the single table, with family 1 of section 5.4, standard threads with a free split: min(BENCH_CPU,
// 7) threads take the 7 tables (the frequencies of k = 1 and 2, then the 5 motifs) one by one from
// an atomic counter, the largest k first, each counting a whole table and writing its lines into
// its own buffer; the buffers are printed in order at the end. Cutting each table into blocks
// counted apart then merged, as the multi table does, cost more memory × time: the blocks of the
// large k each hold most of the keys (JOURNAL.md, opt table). Family 8, early release: each table
// is let go once its lines are written, so that the garbage collector may take it back before the
// 7 tables are done. No other family helps
// Java here: it has neither constant generics to specialize the loop of k (family 2), nor value
// types, inlining control or aliasing annotations (families 3 to 5), nor a standard arena
// (family 7), and the table already holds its keys and counts in arrays of primitives, unboxed
// (family 6).
// The sequence THREE is read from standard input, each letter converted once to a code 0-3; the
// key of every k-mer is recomputed at each position by a loop of k (key * 4 + code, 64 bits). The
// hash table is the one the annex imposes, written here: open addressing, long keys and int counts
// in two arrays (Java has no unsigned integers: the keys hold 36 bits, the counts stay below
// 2^31), capacity 1024 at first, multiplicative hash, linear probing, doubled when more than half
// full. The frequencies are rounded from their exact binary value (BigDecimal, SPEC.md §4.7).

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;

public final class KNucleotide {
    /** The hash table of the annex. A slot is empty when its count is 0: every key held has been
     *  counted at least once. */
    static final class Table {
        long[] keys;
        int[] counts;
        int bits, size;

        Table(int bits) {
            this.bits = bits;
            keys = new long[1 << bits];
            counts = new int[1 << bits];
        }

        int slot(long key) {
            return (int) ((key * 0x9E3779B97F4A7C15L) >>> (64 - bits));
        }

        void add(long key, int n) {
            int mask = counts.length - 1, i = slot(key);
            while (counts[i] != 0) {
                if (keys[i] == key) {
                    counts[i] += n;
                    return;
                }
                i = (i + 1) & mask;
            }
            keys[i] = key;
            counts[i] = n;
            size++;
            if (size * 2 > mask + 1) {
                // more than half full: double, reinsert every entry in slot order
                long[] oldKeys = keys;
                int[] oldCounts = counts;
                bits++;
                size = 0;
                keys = new long[1 << bits];
                counts = new int[1 << bits];
                for (int j = 0; j < oldCounts.length; j++) if (oldCounts[j] != 0) add(oldKeys[j], oldCounts[j]);
            }
        }

        int get(long key) {
            int mask = counts.length - 1;
            for (int i = slot(key); counts[i] != 0; i = (i + 1) & mask) if (keys[i] == key) return counts[i];
            return 0;
        }
    }

    record Entry(long key, int count) {}

    static byte code(byte c) {
        switch (c) {
            case 'A': case 'a': return 0;
            case 'C': case 'c': return 1;
            case 'G': case 'g': return 2;
            case 'T': case 't': return 3;
            default: throw new IllegalArgumentException("not a nucleotide: " + (char) c);
        }
    }

    static void count(byte[] seq, int k, int first, int last, Table table) {
        for (int i = first; i < last; i++) {
            long key = 0;
            for (int j = i; j < i + k; j++) key = key * 4 + seq[j];
            table.add(key, 1);
        }
    }

    static void frequencies(StringBuilder out, Table table, int length, int k) {
        List<Entry> entries = new ArrayList<>(table.size);
        for (int j = 0; j < table.counts.length; j++)
            if (table.counts[j] != 0) entries.add(new Entry(table.keys[j], table.counts[j]));
        entries.sort((a, b) -> a.count() != b.count()
                ? Integer.compare(b.count(), a.count()) : Long.compare(a.key(), b.key()));
        double total = Math.max(length - k + 1, 0);
        for (Entry e : entries) {
            for (int j = 0; j < k; j++) out.append("ACGT".charAt((int) ((e.key() >> (2 * (k - 1 - j))) & 3)));
            // Formatter would round the text of Double.toString, a double rounding (SPEC.md §4.7).
            BigDecimal percent = new BigDecimal(100.0 * e.count() / total).setScale(3, RoundingMode.HALF_EVEN);
            out.append(' ').append(percent.toPlainString()).append('\n');
        }
        out.append('\n');
    }

    static void occurrences(StringBuilder out, Table table, String motif) {
        long key = 0;
        for (int j = 0; j < motif.length(); j++) key = key * 4 + code((byte) motif.charAt(j));
        out.append(table.get(key)).append('\t').append(motif).append('\t').append(table.size).append('\n');
    }

    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
            // unset or not a number: the number of processors
        }
        return Runtime.getRuntime().availableProcessors();
    }

    /** The 7 tables in output order, with their length k. */
    static final String[] MOTIFS = {"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"};
    static final int[] TASK_K = {1, 2, 3, 4, 6, 12, 18};

    /** The lines of the 7 tables, in output order. */
    static StringBuilder[] run(byte[] seq, int nt) throws InterruptedException {
        StringBuilder[] texts = new StringBuilder[7];
        AtomicInteger next = new AtomicInteger();
        Thread[] threads = new Thread[Math.min(nt, 7)];
        for (int t = 0; t < threads.length; t++) {
            threads[t] = new Thread(() -> {
                // Whole tables, the largest k first: no block to merge, and only one table per
                // thread alive at a time (JOURNAL.md, knucleotide opt).
                for (int n; (n = next.getAndIncrement()) < 7;) {
                    int task = 6 - n, k = TASK_K[task];
                    Table table = new Table(10);
                    count(seq, k, 0, Math.max(seq.length - k + 1, 0), table);
                    StringBuilder out = new StringBuilder();
                    if (task < 2) frequencies(out, table, seq.length, k);
                    else occurrences(out, table, MOTIFS[task - 2]);
                    table = null; // family 8: the table, collectable once its lines are written
                    texts[task] = out;
                }
            });
            threads[t].start();
        }
        for (Thread thread : threads) thread.join();
        return texts;
    }

    static final byte[] THREE = {'>', 'T', 'H', 'R', 'E', 'E'};

    /** The lines after the one that starts with ">THREE", up to the next '>' line, as codes 0-3. */
    static byte[] readSequence() throws IOException {
        byte[] input = System.in.readAllBytes();
        byte[] seq = new byte[input.length];
        int len = 0;
        boolean inside = false;
        for (int start = 0, end; start < input.length; start = end + 1) {
            end = start;
            while (end < input.length && input[end] != '\n') end++;
            if (input[start] == '>') {
                if (inside) break;
                inside = end - start >= THREE.length && Arrays.equals(input, start, start + THREE.length, THREE, 0, THREE.length);
            } else if (inside) {
                for (int i = start; i < end; i++) seq[len++] = code(input[i]);
            }
        }
        return Arrays.copyOf(seq, len);
    }

    public static void main(String[] args) throws IOException, InterruptedException {
        int nt = threads();
        byte[] seq = readSequence();
        StringBuilder out = new StringBuilder();
        for (StringBuilder text : run(seq, nt)) out.append(text);
        System.out.print(out);
        System.out.flush();
    }
}
