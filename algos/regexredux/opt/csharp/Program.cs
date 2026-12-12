// regex-redux, optimized table (see algos/OPT.md): the algorithm of the
// multi-thread table, whose ten tasks (task 0: the five replacements one
// after the other; tasks 1 to 9: the nine variant counts) are taken one by one, task 0 first, by
// Parallel.For (at most BENCH_CPU threads); reading and cleaning stay on the main thread.
// (System.Text.RegularExpressions, default options).


using System.Text;
using System.Text.RegularExpressions;

public static class Program
{
    static readonly string[] Variants = {
        "agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
        "ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
        "agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct" };
    static readonly string[][] Iub = {
        new[] { "tHa[Nt]", "<4>" }, new[] { "aND|caN|Ha[DS]|WaS", "<3>" }, new[] { "a[NSt]|BY", "<2>" },
        new[] { "<[^>]*>", "|" }, new[] { "\\|[^|][^|]*\\|", "-" } };

    static int Count(string pattern, string seq)
    {
        int n = 0;
        for (Match m = new Regex(pattern).Match(seq); m.Success; m = m.NextMatch()) n++;
        return n;
    }

    static string Replace(string pattern, string replacement, string seq) => new Regex(pattern).Replace(seq, replacement);

    // Task 0: the five replacements, one after the other; task i (1 to 9): variant i - 1.
    static int Task(int i, string seq)
    {
        if (i == 0)
        {
            string s = seq;
            foreach (var r in Iub) s = Replace(r[0], r[1], s);
            return s.Length;
        }
        return Count(Variants[i - 1], seq);
    }

    static int Threads() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int t) && t > 0 ? t : Environment.ProcessorCount;

    public static void Main()
    {
        var memory = new MemoryStream();
        using (var stdin = Console.OpenStandardInput()) stdin.CopyTo(memory);
        string input = Encoding.Latin1.GetString(memory.GetBuffer(), 0, (int)memory.Length);
        string seq = Replace(">.*\n|\n", "", input);
        int[] results = new int[10];
        int nt = Threads();
        Parallel.For(0, 10, new ParallelOptions { MaxDegreeOfParallelism = nt }, i => results[i] = Task(i, seq));
        var output = new StringBuilder();
        for (int i = 0; i < 9; i++) output.Append(Variants[i]).Append(' ').Append(results[i + 1]).Append('\n');
        output.Append('\n').Append(input.Length).Append('\n').Append(seq.Length).Append('\n').Append(results[0]).Append('\n');
        using var stdout = Console.OpenStandardOutput();
        stdout.Write(Encoding.ASCII.GetBytes(output.ToString()));
    }
}
