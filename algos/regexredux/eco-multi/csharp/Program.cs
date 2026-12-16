// regexredux, écosystème, eco-multi (SPEC.md, annex A.11), with System.Text.RegularExpressions
// (default options: the interpreter, without RegexOptions.Compiled), each pattern compiled where it
// is used (new Regex, outside the cache of the static methods): the eco-single algorithm, whose ten
// tasks (task 0: the five IUB replacements one after the other; tasks 1 to 9: the nine variant
// counts) are split into T = BENCH_CPU (default: the logical processors) static contiguous blocks,
// tasks 10*t/T to 10*(t+1)/T - 1 on thread t (Thread, started once, then joined). Reading the input
// (Latin-1: one char per byte) and cleaning it (">.*\n|\n" replaced by nothing), and the output,
// stay on the main thread.

using System.Text;
using System.Text.RegularExpressions;

public static class Program
{
    static readonly string[] Variants = {
        "agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
        "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
        "agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct" };
    static readonly (string Pattern, string Replacement)[] Iub = {
        ("tHa[Nt]", "<4>"), ("aND|caN|Ha[DS]|WaS", "<3>"), ("a[NSt]|BY", "<2>"),
        ("<[^>]*>", "|"), ("\\|[^|][^|]*\\|", "-") };

    static int Count(string pattern, string seq) => new Regex(pattern).Count(seq);

    static string Replace(string pattern, string replacement, string seq) => new Regex(pattern).Replace(seq, replacement);

    // Task 0: the length after the five IUB replacements; task i (1 to 9): the matches of variant i - 1.
    static int RunTask(int i, string seq)
    {
        if (i > 0) return Count(Variants[i - 1], seq);
        string s = seq;
        foreach (var (pattern, replacement) in Iub) s = Replace(pattern, replacement, s);
        return s.Length;
    }

    // BENCH_CPU when it holds a positive integer, else the logical processors.
    static int Threads() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int t) && t > 0 ? t : Environment.ProcessorCount;

    public static void Main()
    {
        var memory = new MemoryStream();
        using (var stdin = Console.OpenStandardInput()) stdin.CopyTo(memory);
        string input = Encoding.Latin1.GetString(memory.GetBuffer(), 0, (int)memory.Length);
        string seq = Replace(">.*\n|\n", "", input);
        var results = new int[10];
        int nt = Threads();
        var running = new Thread[nt];
        for (int t = 0; t < nt; t++)
        {
            int first = 10 * t / nt, last = 10 * (t + 1) / nt;
            running[t] = new Thread(() =>
            {
                for (int i = first; i < last; i++) results[i] = RunTask(i, seq);
            });
            running[t].Start();
        }
        foreach (var thread in running) thread.Join();
        var output = new StringBuilder();
        for (int i = 1; i < 10; i++) output.Append(Variants[i - 1]).Append(' ').Append(results[i]).Append('\n');
        output.Append('\n').Append(input.Length).Append('\n').Append(seq.Length).Append('\n').Append(results[0]).Append('\n');
        using var stdout = Console.OpenStandardOutput();
        stdout.Write(Encoding.ASCII.GetBytes(output.ToString()));
    }
}
