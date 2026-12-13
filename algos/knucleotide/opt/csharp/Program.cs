// k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
// tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time in two passes of BENCH_CPU workers
// (Parallel.For) taking work from an atomic counter (Interlocked): first the positions of every k
// cut into BENCH_CPU blocks, each counted into a Dictionary of its own, all the blocks taken one by
// one, longest k first; then for every k, largest first, its block tables added into one complete
// table, whose lines go into a StringBuilder, printed in order at the end. No table is counted on a
// single thread, and the threads stay busy until the last block. Every k-mer coded on 2 bits per nucleotide in a 64-bit key and counted in a
// Dictionary<long, int>.

using System.Globalization;
using System.Text;

public static class Program
{
    static long Code(byte c) => c switch { (byte)'A' => 0, (byte)'C' => 1, (byte)'G' => 2, _ => 3 };

    static void Count(byte[] seq, int k, int first, int last, Dictionary<long, int> table)
    {
        for (int i = first; i < last; i++)
        {
            long key = 0;
            for (int j = 0; j < k; j++) key = key * 4 + Code(seq[i + j]);
            table.TryGetValue(key, out int n);
            table[key] = n + 1;
        }
    }

    static void Frequencies(StringBuilder output, Dictionary<long, int> table, int len, int k)
    {
        var entries = table.ToList();
        entries.Sort((a, b) => a.Value != b.Value ? b.Value.CompareTo(a.Value) : a.Key.CompareTo(b.Key));
        double total = len - k + 1;
        foreach (var e in entries)
        {
            var text = new StringBuilder();
            for (int j = 0; j < k; j++) text.Append("ACGT"[(int)((e.Key >> (2 * (k - 1 - j))) & 3)]);
            output.Append(text).Append(' ').Append((100.0 * e.Value / total).ToString("F3", CultureInfo.InvariantCulture)).Append('\n');
        }
        output.Append('\n');
    }

    static void Occurrences(StringBuilder output, Dictionary<long, int> table, string motif)
    {
        long key = 0;
        foreach (char c in motif) key = key * 4 + Code((byte)c);
        output.Append(table.GetValueOrDefault(key)).Append('\t').Append(motif).Append('\n');
    }

    static int Threads() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int t) && t > 0 ? t : Environment.ProcessorCount;

    // Runs work(i) for i = 0 .. n-1 on nt workers taking i from an atomic counter.
    static void Run(int nt, int n, Action<int> work)
    {
        int next = -1;
        Parallel.For(0, nt, new ParallelOptions { MaxDegreeOfParallelism = nt }, _ =>
        {
            for (int i = Interlocked.Increment(ref next); i < n; i = Interlocked.Increment(ref next)) work(i);
        });
    }

    public static void Main()
    {
        var memory = new MemoryStream();
        using (var stdin = Console.OpenStandardInput()) stdin.CopyTo(memory);
        byte[] input = memory.GetBuffer();
        int size = (int)memory.Length;
        byte[] seq = new byte[size];
        int len = 0;
        bool inside = false;
        for (int pos = 0; pos < size;)
        {
            int end = Array.IndexOf(input, (byte)'\n', pos, size - pos);
            if (end < 0) end = size;
            if (input[pos] == '>')
            {
                if (inside) break;
                inside = Encoding.ASCII.GetString(input, pos, end - pos).StartsWith(">THREE", StringComparison.Ordinal);
            }
            else if (inside)
            {
                for (int i = pos; i < end; i++) seq[len++] = (byte)char.ToUpperInvariant((char)input[i]);
            }
            pos = end + 1;
        }
        // Job j: Frequencies(1), Frequencies(2), then the five motifs, of length kOf[j];
        // tables[j * nt + b]: block b of job j.
        var motifs = new[] { "GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT" };
        int[] kOf = { 1, 2, 3, 4, 6, 12, 18 };
        int nt = Threads(), length = len;
        var tables = new Dictionary<long, int>[7 * nt];
        // Counting: block b of job j covers the positions n*b/nt .. n*(b+1)/nt, longest k first.
        Run(nt, 7 * nt, i =>
        {
            int j = 6 - i / nt, b = i % nt, k = kOf[j], n = Math.Max(length - k + 1, 0);
            var table = tables[j * nt + b] = new Dictionary<long, int>();
            Count(seq, k, (int)((long)n * b / nt), (int)((long)n * (b + 1) / nt), table);
        });
        // Adding up: the block tables of each job into one complete table, largest first.
        var texts = new StringBuilder[7];
        Run(nt, 7, i =>
        {
            int j = 6 - i;
            var table = tables[j * nt];
            for (int b = 1; b < nt; b++)
            {
                foreach (var e in tables[j * nt + b])
                {
                    table.TryGetValue(e.Key, out int n);
                    table[e.Key] = n + e.Value;
                }
                tables[j * nt + b] = null!;
            }
            texts[j] = new StringBuilder();
            if (j < 2) Frequencies(texts[j], table, length, j + 1);
            else Occurrences(texts[j], table, motifs[j - 2]);
            tables[j * nt] = null!;
        });
        var output = new StringBuilder();
        foreach (var t in texts) output.Append(t);
        using var stdout = Console.OpenStandardOutput();
        stdout.Write(Encoding.ASCII.GetBytes(output.ToString()));
    }
}
