// regex-redux, optimized table (see algos/OPT.md): the algorithm of the multi-thread table, whose
// ten tasks (task 0: the five replacements one after the other; tasks 1 to 9: the nine variant
// counts) are taken one by one, task 0 first, by a fixed pool of BENCH_CPU threads
// (ExecutorService); reading and cleaning stay on the main thread. (java.util.regex).


import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;

public final class RegexRedux {
    static final String[] VARIANTS = {
        "agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
        "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
        "agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct"};
    static final String[][] IUB = {
        {"tHa[Nt]", "<4>"}, {"aND|caN|Ha[DS]|WaS", "<3>"}, {"a[NSt]|BY", "<2>"},
        {"<[^>]*>", "|"}, {"\\|[^|][^|]*\\|", "-"}};

    static int count(String pattern, String seq) {
        Matcher m = Pattern.compile(pattern).matcher(seq);
        int n = 0;
        while (m.find()) n++;
        return n;
    }

    static String replace(String pattern, String replacement, String seq) {
        return Pattern.compile(pattern).matcher(seq).replaceAll(replacement);
    }

    /** Task 0: the five replacements, one after the other; task i (1 to 9): variant i - 1. */
    static int task(int i, String seq) {
        if (i == 0) {
            String s = seq;
            for (String[] r : IUB) s = replace(r[0], r[1], s);
            return s.length();
        }
        return count(VARIANTS[i - 1], seq);
    }

    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
        }
        return Runtime.getRuntime().availableProcessors();
    }

    public static void main(String[] args) throws IOException, InterruptedException {
        String input = new String(System.in.readAllBytes(), StandardCharsets.ISO_8859_1);
        String seq = replace(">.*\n|\n", "", input);
        int[] results = new int[10];
        int nt = threads();
        ExecutorService pool = Executors.newFixedThreadPool(nt);
        for (int i = 0; i < 10; i++) {
            int task = i;
            pool.execute(() -> results[task] = task(task, seq));
        }
        pool.shutdown();
        pool.awaitTermination(1, TimeUnit.DAYS);
        StringBuilder out = new StringBuilder();
        for (int i = 0; i < 9; i++) out.append(VARIANTS[i]).append(' ').append(results[i + 1]).append('\n');
        out.append('\n').append(input.length()).append('\n').append(seq.length()).append('\n').append(results[0]).append('\n');
        System.out.print(out);
        System.out.flush();
    }
}
