// k-nucleotide, eco-multi table (SPEC.md, annex A.7): the algorithm of the eco-single table, whose
// count of each length k is split into T = BENCH_CPU contiguous blocks of positions, one Thread per
// block (created then joined for every k), each counting into its own HashMap<Long, Integer>
// (default hashing); the main thread then adds every entry of tables 1..T-1 into table 0. The
// sequence THREE is read from standard input, each letter converted once to a code 0-3; the key of
// every k-mer is recomputed at each position by a loop of k (key * 4 + code, 64 bits). Prints the
// frequencies of the 1-mers and 2-mers, rounded from their exact binary value (BigDecimal,
// SPEC.md §4.7), then for each of 5 motifs its count and the number of keys of its table.

import java.io.IOException;
import java.math.BigDecimal;
import java.math.RoundingMode;
import java.util.ArrayList;
import java.util.Arrays;
import java.util.HashMap;
import java.util.List;
import java.util.Map;

public final class KNucleotide {
    static byte code(byte c) {
        switch (c) {
            case 'A': case 'a': return 0;
            case 'C': case 'c': return 1;
            case 'G': case 'g': return 2;
            case 'T': case 't': return 3;
            default: throw new IllegalArgumentException("not a nucleotide: " + (char) c);
        }
    }

    static void count(byte[] seq, int k, int first, int last, HashMap<Long, Integer> table) {
        for (int i = first; i < last; i++) {
            long key = 0;
            for (int j = i; j < i + k; j++) key = key * 4 + seq[j];
            table.merge(key, 1, Integer::sum);
        }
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

    static HashMap<Long, Integer> tableOf(byte[] seq, int k, int nt) throws InterruptedException {
        long positions = Math.max(seq.length - k + 1, 0);
        @SuppressWarnings({"unchecked", "rawtypes"})
        HashMap<Long, Integer>[] tables = new HashMap[nt];
        Thread[] threads = new Thread[nt];
        for (int t = 0; t < nt; t++) {
            int b = t, first = (int) (positions * t / nt), last = (int) (positions * (t + 1) / nt);
            threads[t] = new Thread(() -> {
                HashMap<Long, Integer> table = new HashMap<>();
                count(seq, k, first, last, table);
                tables[b] = table;
            });
            threads[t].start();
        }
        for (Thread thread : threads) thread.join();
        for (int t = 1; t < nt; t++)
            for (Map.Entry<Long, Integer> e : tables[t].entrySet()) tables[0].merge(e.getKey(), e.getValue(), Integer::sum);
        return tables[0];
    }

    static void frequencies(StringBuilder out, byte[] seq, int k, int nt) throws InterruptedException {
        List<Map.Entry<Long, Integer>> entries = new ArrayList<>(tableOf(seq, k, nt).entrySet());
        entries.sort((a, b) -> !a.getValue().equals(b.getValue())
                ? Integer.compare(b.getValue(), a.getValue()) : Long.compare(a.getKey(), b.getKey()));
        double total = Math.max(seq.length - k + 1, 0);
        for (Map.Entry<Long, Integer> e : entries) {
            long key = e.getKey();
            for (int j = 0; j < k; j++) out.append("ACGT".charAt((int) ((key >> (2 * (k - 1 - j))) & 3)));
            // Formatter would round the text of Double.toString, a double rounding (SPEC.md §4.7).
            BigDecimal percent = new BigDecimal(100.0 * e.getValue() / total).setScale(3, RoundingMode.HALF_EVEN);
            out.append(' ').append(percent.toPlainString()).append('\n');
        }
        out.append('\n');
    }

    static void occurrences(StringBuilder out, byte[] seq, String motif, int nt) throws InterruptedException {
        HashMap<Long, Integer> table = tableOf(seq, motif.length(), nt);
        long key = 0;
        for (int j = 0; j < motif.length(); j++) key = key * 4 + code((byte) motif.charAt(j));
        out.append(table.getOrDefault(key, 0)).append('\t').append(motif).append('\t').append(table.size()).append('\n');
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
        frequencies(out, seq, 1, nt);
        frequencies(out, seq, 2, nt);
        for (String motif : new String[] {"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"})
            occurrences(out, seq, motif, nt);
        System.out.print(out);
        System.out.flush();
    }
}
