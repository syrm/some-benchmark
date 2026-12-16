// k-nucleotide, eco-multi table (SPEC.md, annex A.7): the algorithm of the eco-single table, whose
// count of each length k is split into T = BENCH_CPU contiguous blocks of positions, one Thread per
// block (created then joined for every k), each counting into its own Dictionary<long, int>
// (default comparer); the main thread then adds every entry of tables 1..T-1 into table 0. The
// sequence THREE is read from standard input, each letter converted once to a code 0-3; the key of
// every k-mer is recomputed at each position by a loop of k (key * 4 + code, 64 bits). Prints the
// frequencies of the 1-mers and 2-mers, then for each of 5 motifs its count and the number of keys
// of its table.

using System.Globalization;
using System.Text;

public static class Program
{
    static byte Code(byte c)
    {
        switch (c)
        {
            case (byte)'A': case (byte)'a': return 0;
            case (byte)'C': case (byte)'c': return 1;
            case (byte)'G': case (byte)'g': return 2;
            case (byte)'T': case (byte)'t': return 3;
            default: throw new InvalidDataException("not a nucleotide: " + (char)c);
        }
    }

    static void Count(byte[] seq, int k, int first, int last, Dictionary<long, int> table)
    {
        for (int i = first; i < last; i++)
        {
            long key = 0;
            for (int j = i; j < i + k; j++) key = key * 4 + seq[j];
            table.TryGetValue(key, out int n);
            table[key] = n + 1;
        }
    }

    static int Threads() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int t) && t > 0 ? t : Environment.ProcessorCount;

    static Dictionary<long, int> TableOf(byte[] seq, int k, int nt)
    {
        long positions = Math.Max(seq.Length - k + 1, 0);
        var tables = new Dictionary<long, int>[nt];
        var threads = new Thread[nt];
        for (int t = 0; t < nt; t++)
        {
            int b = t, first = (int)(positions * t / nt), last = (int)(positions * (t + 1) / nt);
            threads[t] = new Thread(() =>
            {
                var table = new Dictionary<long, int>();
                Count(seq, k, first, last, table);
                tables[b] = table;
            });
            threads[t].Start();
        }
        foreach (var thread in threads) thread.Join();
        for (int t = 1; t < nt; t++)
        {
            foreach (var e in tables[t])
            {
                tables[0].TryGetValue(e.Key, out int n);
                tables[0][e.Key] = n + e.Value;
            }
        }
        return tables[0];
    }

    static void Frequencies(StringBuilder output, byte[] seq, int k, int nt)
    {
        var entries = new List<KeyValuePair<long, int>>(TableOf(seq, k, nt));
        entries.Sort((a, b) => a.Value != b.Value ? b.Value.CompareTo(a.Value) : a.Key.CompareTo(b.Key));
        double total = Math.Max(seq.Length - k + 1, 0);
        foreach (var e in entries)
        {
            for (int j = 0; j < k; j++) output.Append("ACGT"[(int)((e.Key >> (2 * (k - 1 - j))) & 3)]);
            // Since .NET Core 3.0, "F3" rounds from the exact binary value, as SPEC.md §4.7 asks.
            output.Append(' ').Append((100.0 * e.Value / total).ToString("F3", CultureInfo.InvariantCulture)).Append('\n');
        }
        output.Append('\n');
    }

    static void Occurrences(StringBuilder output, byte[] seq, string motif, int nt)
    {
        var table = TableOf(seq, motif.Length, nt);
        long key = 0;
        foreach (char c in motif) key = key * 4 + Code((byte)c);
        table.TryGetValue(key, out int n);
        output.Append(n).Append('\t').Append(motif).Append('\t').Append(table.Count).Append('\n');
    }

    /// The lines after the one that starts with ">THREE", up to the next '>' line, as codes 0-3.
    static byte[] ReadSequence()
    {
        var memory = new MemoryStream();
        using (var stdin = Console.OpenStandardInput()) stdin.CopyTo(memory);
        byte[] input = memory.GetBuffer();
        int size = (int)memory.Length;
        byte[] seq = new byte[size];
        int len = 0;
        bool inside = false;
        int start = 0;
        while (start < size)
        {
            int end = Array.IndexOf(input, (byte)'\n', start, size - start);
            if (end < 0) end = size;
            if (input[start] == (byte)'>')
            {
                if (inside) break;
                inside = Encoding.ASCII.GetString(input, start, end - start).StartsWith(">THREE", StringComparison.Ordinal);
            }
            else if (inside)
            {
                for (int i = start; i < end; i++) seq[len++] = Code(input[i]);
            }
            start = end + 1;
        }
        Array.Resize(ref seq, len);
        return seq;
    }

    public static void Main()
    {
        int nt = Threads();
        byte[] seq = ReadSequence();
        var output = new StringBuilder();
        Frequencies(output, seq, 1, nt);
        Frequencies(output, seq, 2, nt);
        foreach (string motif in new[] { "GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT" })
            Occurrences(output, seq, motif, nt);
        byte[] bytes = Encoding.ASCII.GetBytes(output.ToString());
        using var stdout = Console.OpenStandardOutput();
        stdout.Write(bytes, 0, bytes.Length);
    }
}
