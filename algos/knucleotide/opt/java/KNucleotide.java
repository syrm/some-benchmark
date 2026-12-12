// k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
// tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time, one task each on a fixed pool of
// BENCH_CPU threads (ExecutorService), submitted longest k first; each task writes its lines into a
// StringBuilder, printed in order at the end. Every k-mer coded on 2 bits per nucleotide in a
// 64-bit key and counted in a HashMap<Long, Integer>.

import java.io.IOException;
import java.util.ArrayList;
import java.util.HashMap;
import java.util.List;
import java.util.Locale;
import java.util.Map;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public final class KNucleotide {
    static long code(byte c) {
        switch (c) {
            case 'A': return 0;
            case 'C': return 1;
            case 'G': return 2;
            default: return 3;
        }
    }

    static void count(byte[] seq, int k, int first, int last, Map<Long, Integer> table) {
        for (int i = first; i < last; i++) {
            long key = 0;
            for (int j = 0; j < k; j++) key = key * 4 + code(seq[i + j]);
            table.merge(key, 1, Integer::sum);
        }
    }

    static Map<Long, Integer> tableOf(byte[] seq, int len, int k) {
        Map<Long, Integer> table = new HashMap<>();
        if (len >= k) count(seq, k, 0, len - k + 1, table);
        return table;
    }

    static void frequencies(StringBuilder out, byte[] seq, int len, int k) {
        List<Map.Entry<Long, Integer>> entries = new ArrayList<>(tableOf(seq, len, k).entrySet());
        entries.sort((a, b) -> !a.getValue().equals(b.getValue())
                ? Integer.compare(b.getValue(), a.getValue()) : Long.compare(a.getKey(), b.getKey()));
        double total = len - k + 1;
        for (Map.Entry<Long, Integer> e : entries) {
            StringBuilder text = new StringBuilder();
            for (int j = 0; j < k; j++) text.append("ACGT".charAt((int) ((e.getKey() >> (2 * (k - 1 - j))) & 3)));
            out.append(String.format(Locale.ROOT, "%s %.3f\n", text, 100.0 * e.getValue() / total));
        }
        out.append('\n');
    }

    static void occurrences(StringBuilder out, byte[] seq, int len, String motif) {
        Map<Long, Integer> table = tableOf(seq, len, motif.length());
        long key = 0;
        for (int j = 0; j < motif.length(); j++) key = key * 4 + code((byte) motif.charAt(j));
        out.append(table.getOrDefault(key, 0)).append('\t').append(motif).append('\n');
    }

    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
        }
        return Runtime.getRuntime().availableProcessors();
    }

    public static void main(String[] args) throws IOException {
        byte[] input = System.in.readAllBytes();
        byte[] seq = new byte[input.length];
        int len = 0;
        boolean inside = false;
        for (int pos = 0; pos < input.length;) {
            int end = pos;
            while (end < input.length && input[end] != '\n') end++;
            if (input[pos] == '>') {
                if (inside) break;
                inside = new String(input, pos, end - pos, java.nio.charset.StandardCharsets.US_ASCII).startsWith(">THREE");
            } else if (inside) {
                for (int i = pos; i < end; i++) seq[len++] = (byte) Character.toUpperCase(input[i]);
            }
            pos = end + 1;
        }
        // Job j: frequencies(1), frequencies(2), then the five motifs; submitted longest k first.
        String[] motifs = {"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"};
        StringBuilder[] texts = new StringBuilder[7];
        List<Future<?>> done = new ArrayList<>();
        ExecutorService pool = Executors.newFixedThreadPool(threads());
        int length = len;
        for (int j = 6; j >= 0; j--) {
            int job = j;
            texts[j] = new StringBuilder();
            done.add(pool.submit(() -> {
                if (job < 2) frequencies(texts[job], seq, length, job + 1);
                else occurrences(texts[job], seq, length, motifs[job - 2]);
            }));
        }
        for (Future<?> f : done) {
            try {
                f.get();
            } catch (InterruptedException | ExecutionException e) {
                throw new IOException(e);
            }
        }
        pool.shutdown();
        StringBuilder out = new StringBuilder();
        for (StringBuilder t : texts) out.append(t);
        System.out.print(out);
        System.out.flush();
    }
}
