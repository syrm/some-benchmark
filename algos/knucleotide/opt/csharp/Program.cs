// k-nucleotide, opt table (SPEC.md, section 5.4 and annex A.7): the algorithm and the hash table of
// the single table, with family 1 of section 5.4, standard threads with a free split: the positions
// of each of the 7 tables (the frequencies of k = 1 and 2, then the 5 motifs) are cut into
// BENCH_CPU contiguous blocks, each counted into its own table. BENCH_CPU threads take the
// 7 x BENCH_CPU blocks one by one from an atomic counter (Interlocked), the largest k first. The
// thread that finishes the last block of a table adds the occupied slots of its blocks
// 1..BENCH_CPU-1, in slot order, into block 0 (as the multi table does) and writes its lines into
// its own buffer, while the other threads go on counting; the buffers are printed in order at the
// end. The table already holds its keys and counts in arrays of integers, unboxed (families 3
// and 6); C# has no standard arena (family 7).
// The sequence THREE is read from standard input, each letter converted once to a code 0-3; the
// key of every k-mer is recomputed at each position by a loop of k (key * 4 + code, 64 bits). The
// hash table is the one the annex imposes, written here: open addressing, ulong keys and uint
// counts in two arrays, capacity 1024 at first, multiplicative hash, linear probing, doubled when
// more than half full.

using System.Globalization;
using System.Text;

public static class Program
{
    /// The hash table of the annex. A slot is empty when its count is 0: every key held has been
    /// counted at least once.
    sealed class Table
    {
        public ulong[] Keys;
        public uint[] Counts;
        public int Bits, Size;

        public Table(int bits)
        {
            Bits = bits;
            Keys = new ulong[1 << bits];
            Counts = new uint[1 << bits];
        }

        int Slot(ulong key) => (int)(unchecked(key * 0x9E3779B97F4A7C15UL) >> (64 - Bits));

        public void Add(ulong key, uint n)
        {
            int mask = Counts.Length - 1, i = Slot(key);
            while (Counts[i] != 0)
            {
                if (Keys[i] == key)
                {
                    Counts[i] += n;
                    return;
                }
                i = (i + 1) & mask;
            }
            Keys[i] = key;
            Counts[i] = n;
            Size++;
            if (Size * 2 > mask + 1)
            {
                // more than half full: double, reinsert every entry in slot order
                ulong[] oldKeys = Keys;
                uint[] oldCounts = Counts;
                Bits++;
                Size = 0;
                Keys = new ulong[1 << Bits];
                Counts = new uint[1 << Bits];
                for (int j = 0; j < oldCounts.Length; j++)
                    if (oldCounts[j] != 0) Add(oldKeys[j], oldCounts[j]);
            }
        }

        public uint Get(ulong key)
        {
            int mask = Counts.Length - 1;
            for (int i = Slot(key); Counts[i] != 0; i = (i + 1) & mask)
                if (Keys[i] == key) return Counts[i];
            return 0;
        }
    }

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

    static void Count(byte[] seq, int k, int first, int last, Table table)
    {
        for (int i = first; i < last; i++)
        {
            ulong key = 0;
            for (int j = i; j < i + k; j++) key = key * 4 + seq[j];
            table.Add(key, 1);
        }
    }

    static void Frequencies(StringBuilder output, Table table, int length, int k)
    {
        var entries = new List<(ulong Key, uint Value)>(table.Size);
        for (int j = 0; j < table.Counts.Length; j++)
            if (table.Counts[j] != 0) entries.Add((table.Keys[j], table.Counts[j]));
        entries.Sort((a, b) => a.Value != b.Value ? b.Value.CompareTo(a.Value) : a.Key.CompareTo(b.Key));
        double total = Math.Max(length - k + 1, 0);
        foreach (var e in entries)
        {
            for (int j = 0; j < k; j++) output.Append("ACGT"[(int)((e.Key >> (2 * (k - 1 - j))) & 3)]);
            // Since .NET Core 3.0, "F3" rounds from the exact binary value, as SPEC.md §4.7 asks.
            output.Append(' ').Append((100.0 * e.Value / total).ToString("F3", CultureInfo.InvariantCulture)).Append('\n');
        }
        output.Append('\n');
    }

    static void Occurrences(StringBuilder output, Table table, string motif)
    {
        ulong key = 0;
        foreach (char c in motif) key = key * 4 + Code((byte)c);
        output.Append(table.Get(key)).Append('\t').Append(motif).Append('\t').Append(table.Size).Append('\n');
    }

    static int Threads() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int t) && t > 0 ? t : Environment.ProcessorCount;

    // The 7 tables in output order, with their length k.
    static readonly string[] Motifs = { "GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT" };
    static readonly int[] TaskK = { 1, 2, 3, 4, 6, 12, 18 };

    /// The lines of the 7 tables, in output order.
    static StringBuilder[] Run(byte[] seq, int nt)
    {
        // Block b of table task is blocks[task * nt + b], until the last block of the table merges them.
        var blocks = new Table[7 * nt];
        var left = new int[7];
        Array.Fill(left, nt);
        var texts = new StringBuilder[7];
        int next = -1;
        var threads = new Thread[nt];
        for (int t = 0; t < nt; t++)
        {
            threads[t] = new Thread(() =>
            {
                while (true)
                {
                    int n = Interlocked.Increment(ref next);
                    if (n >= 7 * nt) break;
                    int task = 6 - n / nt, b = n % nt, k = TaskK[task];
                    long positions = Math.Max(seq.Length - k + 1, 0);
                    var table = new Table(10);
                    Count(seq, k, (int)(positions * b / nt), (int)(positions * (b + 1) / nt), table);
                    blocks[task * nt + b] = table;
                    // The thread whose decrement reaches 0 sees the tables stored by the others.
                    if (Interlocked.Decrement(ref left[task]) > 0) continue;
                    table = blocks[task * nt];
                    for (int o = 1; o < nt; o++)
                    {
                        var other = blocks[task * nt + o];
                        for (int j = 0; j < other.Counts.Length; j++)
                            if (other.Counts[j] != 0) table.Add(other.Keys[j], other.Counts[j]);
                    }
                    var output = new StringBuilder();
                    if (task < 2) Frequencies(output, table, seq.Length, k);
                    else Occurrences(output, table, Motifs[task - 2]);
                    texts[task] = output;
                }
            });
            threads[t].Start();
        }
        foreach (var thread in threads) thread.Join();
        return texts;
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
        foreach (StringBuilder text in Run(seq, nt)) output.Append(text);
        byte[] bytes = Encoding.ASCII.GetBytes(output.ToString());
        using var stdout = Console.OpenStandardOutput();
        stdout.Write(bytes, 0, bytes.Length);
    }
}
