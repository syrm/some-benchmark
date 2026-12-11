// Benchmarks Game fasta, single thread: a port to C# of the Tenor program examples/fasta/src, same
// algorithm (not a Benchmarks Game program): 12-lane LCG with the exact 12-step jump-ahead (5 steps
// of the 12 lanes per line of 60), a selection table (one load per nucleotide) and output buffers
// of 4096 lines. The multithreaded version is fasta-csharp-jump.cs.

using System.Text;

public static class Program
{
    const uint IM = 139968, IA = 3877, IC = 29573;
    // Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^32 before the %).
    const uint A12 = 2449, C12 = 133476;
    // Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
    const ulong INV_IA = 80941;
    const int LINE = 60, BUFFER_LINES = 4096, REPEAT_TILES = 16;

    const string ALU =
        "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" +
        "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" +
        "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" +
        "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" +
        "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" +
        "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" +
        "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

    // Standard output, unbuffered (the program writes buffers of 4096 lines).
    static readonly Stream Out = Console.OpenStandardOutput();
    static readonly byte[] Buffer = new byte[BUFFER_LINES * (LINE + 1)];

    static void Write(string s) => Out.Write(Encoding.ASCII.GetBytes(s));

    // Previous LCG state: inverse of s -> (s * IA + IC) % IM.
    static uint PrevSeed(uint s) => (uint) ((s + (ulong) (IM - IC)) * INV_IA % IM);

    // Nucleotide selected for each generator output r: the first symbol whose cumulative
    // probability exceeds r / IM (the last symbol if none does).
    static byte[] SelectionTable(string symbols, double[] probabilities)
    {
        var table = new byte[IM];
        double sum = probabilities[0];
        int j = 0;
        for (int i = 0; i < IM; i++)
        {
            double r = (double) i / IM;
            while (j + 1 < symbols.Length && r >= sum) sum += probabilities[++j];
            table[i] = (byte) symbols[j];
        }
        return table;
    }

    // The ALU sequence repeated over count nucleotides, in lines of 60.
    static void Repeat(string header, long count)
    {
        Write(header);
        int len = ALU.Length, periodBytes = len * (LINE + 1);
        var tiled = new byte[periodBytes * REPEAT_TILES];
        int p = 0;
        for (int line = 0; line < len; line++)
        {
            for (int c = 0; c < LINE; c++) tiled[p++] = (byte) ALU[(line * LINE + c) % len];
            tiled[p++] = (byte) '\n';
        }
        for (int t = 1; t < REPEAT_TILES; t++) Array.Copy(tiled, 0, tiled, t * periodBytes, periodBytes);
        long periods = count / ((long) len * LINE);
        for (long i = 0; i < periods / REPEAT_TILES; i++) Out.Write(tiled);
        Out.Write(tiled, 0, (int) (periods % REPEAT_TILES) * periodBytes);
        int rest = (int) (count - periods * len * LINE);
        Out.Write(tiled, 0, rest + rest / LINE);
        if (rest % LINE != 0) Write("\n");
    }

    // count nucleotides drawn from table after generator state seed, in lines of 60; returns the
    // state after the last one.
    static uint Random(string header, uint seed, long count, byte[] table)
    {
        Write(header);
        var buffer = Buffer;
        for (int l = 0; l < BUFFER_LINES; l++) buffer[l * (LINE + 1) + LINE] = (byte) '\n';
        uint s = seed;
        long fullLines = count / LINE;
        if (fullLines > 0)
        {
            Span<uint> lanes = stackalloc uint[12];
            lanes[11] = s;
            for (int j = 10; j >= 0; j--) lanes[j] = PrevSeed(lanes[j + 1]);
            for (long done = 0; done < fullLines;)
            {
                int batch = (int) Math.Min(fullLines - done, BUFFER_LINES);
                for (int l = 0, b = 0; l < batch; l++, b += LINE + 1)
                {
                    for (int g = 0; g < LINE; g += 12)
                    {
                        for (int k = 0; k < 12; k++)
                        {
                            uint v = (lanes[k] * A12 + C12) % IM;
                            lanes[k] = v;
                            buffer[b + g + k] = table[v];
                        }
                    }
                }
                Out.Write(buffer, 0, batch * (LINE + 1));
                done += batch;
            }
            s = lanes[11];
        }
        int rem = (int) (count - fullLines * LINE);
        if (rem > 0)
        {
            for (int i = 0; i < rem; i++)
            {
                s = (s * IA + IC) % IM;
                buffer[i] = table[s];
            }
            buffer[rem] = (byte) '\n';
            Out.Write(buffer, 0, rem + 1);
        }
        return s;
    }

    public static void Main(string[] args)
    {
        long n = args.Length > 0 ? long.Parse(args[0]) : 1000;
        Repeat(">ONE Homo sapiens alu\n", n * 2);
        var iub = SelectionTable("acgtBDHKMNRSVWY",
            new[] { 0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02 });
        uint seed = Random(">TWO IUB ambiguity codes\n", 42, n * 3, iub);
        var homo = SelectionTable("acgt", new[] { 0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008 });
        Random(">THREE Homo sapiens frequency\n", seed, n * 5, homo);
        Out.Flush();
    }
}
