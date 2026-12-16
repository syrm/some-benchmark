// regexredux, écosystème, eco-multi (SPEC.md, annex A.11), with java.util.regex (default
// options), each pattern compiled where it is used: the eco-single algorithm, whose ten tasks
// (task 0: the five IUB replacements one after the other; tasks 1 to 9: the nine variant counts)
// are split into T = BENCH_CPU (default: the logical processors) static contiguous blocks, tasks
// 10*t/T to 10*(t+1)/T - 1 on thread t (Thread, started once, then joined). Reading the input
// (ISO-8859-1: one char per byte) and cleaning it (">.*\n|\n" replaced by nothing), and the
// output, stay on the main thread.

import java.io.IOException;
import java.nio.charset.StandardCharsets;
import java.util.regex.Matcher;
import java.util.regex.Pattern;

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

    /** Task 0: the length after the five IUB replacements; task i (1 to 9): the matches of variant i - 1. */
    static int task(int i, String seq) {
        if (i > 0) return count(VARIANTS[i - 1], seq);
        String s = seq;
        for (String[] r : IUB) s = replace(r[0], r[1], s);
        return s.length();
    }

    /** BENCH_CPU when it holds a positive integer, else the logical processors. */
    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
            // unset or not a number
        }
        return Runtime.getRuntime().availableProcessors();
    }

    public static void main(String[] args) throws IOException, InterruptedException {
        String input = new String(System.in.readAllBytes(), StandardCharsets.ISO_8859_1);
        String seq = replace(">.*\n|\n", "", input);
        int[] results = new int[10];
        int nt = threads();
        Thread[] running = new Thread[nt];
        for (int t = 0; t < nt; t++) {
            int first = 10 * t / nt, last = 10 * (t + 1) / nt;
            running[t] = new Thread(() -> {
                for (int i = first; i < last; i++) results[i] = task(i, seq);
            });
            running[t].start();
        }
        for (Thread t : running) t.join();
        StringBuilder out = new StringBuilder();
        for (int i = 1; i < 10; i++) out.append(VARIANTS[i - 1]).append(' ').append(results[i]).append('\n');
        out.append('\n').append(input.length()).append('\n').append(seq.length()).append('\n').append(results[0]).append('\n');
        System.out.print(out);
        System.out.flush();
    }
}
