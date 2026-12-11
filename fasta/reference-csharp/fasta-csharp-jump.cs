// Benchmarks Game fasta, multithreaded without any sequential section: a port to C# of the Rust
// program reference-rust/fasta-rust-jump (itself a port of the Tenor program src-threads-jump),
// same algorithm (not a Benchmarks Game program).
//
// The random sequences are cut into blocks of 16384 lines and each block computes the generator
// state at its start by an exact jump-ahead (the generator is an affine map modulo IM, so n steps
// are one affine map, composed by squaring). Inside a block: 12-lane LCG with the 12-step jump and
// a selection table (one load per nucleotide). Worker threads (BENCH_CPU, else the available
// processors) take the blocks in turn; only the output is ordered: a block is written after the
// previous one, and its writer wakes only the worker of the next block (one semaphore per worker).

using System.Text;

public static class Program
{
    const uint IM = 139968, IA = 3877, IC = 29573;
    // Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^32 before the %).
    const uint A12 = 2449, C12 = 133476;
    // Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
    const ulong INV_IA = 80941;
    const int LINE = 60, BLOCK_LINES = 16384, BLOCK = BLOCK_LINES * LINE, REPEAT_TILES = 16;

    const string ALU =
        "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" +
        "GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" +
        "CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" +
        "ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" +
        "GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" +
        "AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" +
        "AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA";

    // Standard output, unbuffered (the blocks are large).
    static readonly Stream Out = Console.OpenStandardOutput();

    static void Write(string s) => Out.Write(Encoding.ASCII.GetBytes(s));

    // Previous LCG state: inverse of s -> (s * IA + IC) % IM.
    static uint PrevSeed(uint s) => (uint) ((s + (ulong) (IM - IC)) * INV_IA % IM);

    // The generator state n steps after s: the affine map s -> (IA * s + IC) % IM applied n times.
    static uint Jump(uint s, ulong n)
    {
        ulong a = 1, c = 0, ba = IA, bc = IC;
        for (; n > 0; n >>= 1)
        {
            if ((n & 1) == 1)
            {
                a = ba * a % IM;
                c = (ba * c + bc) % IM;
            }
            bc = (ba * bc + bc) % IM;
            ba = ba * ba % IM;
        }
        return (uint) ((a * s + c) % IM);
    }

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

    // Fills lines of 60 nucleotides (each followed by its newline, already in place) that follow
    // state s: 12 independent lanes, each advanced by the 12-step jump.
    static void FillLines(byte[] buffer, int lines, uint s, byte[] table)
    {
        Span<uint> lanes = stackalloc uint[12];
        lanes[11] = s;
        for (int j = 10; j >= 0; j--) lanes[j] = PrevSeed(lanes[j + 1]);
        for (int l = 0, b = 0; l < lines; l++, b += LINE + 1)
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
    }

    // Writes count nucleotides drawn from table, after generator state seed, with threads workers.
    static void Random(string header, uint seed, long count, byte[] table, int threads)
    {
        Write(header);
        int blocks = (int) ((count + BLOCK - 1) / BLOCK);
        int n = Math.Min(threads, blocks);
        if (n == 0) return;
        var turns = new SemaphoreSlim[n];
        for (int i = 0; i < n; i++) turns[i] = new SemaphoreSlim(i == 0 ? 1 : 0);
        var workers = new Thread[n];
        for (int i = 0; i < n; i++)
        {
            int first = i;
            workers[i] = new Thread(() =>
            {
                var buffer = new byte[BLOCK_LINES * (LINE + 1)];
                for (int l = 0; l < BLOCK_LINES; l++) buffer[l * (LINE + 1) + LINE] = (byte) '\n';
                for (int b = first; b < blocks; b += n)
                {
                    long start = (long) b * BLOCK;
                    int len = (int) Math.Min(count - start, BLOCK);
                    uint s = Jump(seed, (ulong) start);
                    int lines = len / LINE, bytes = lines * (LINE + 1), rem = len - lines * LINE;
                    FillLines(buffer, lines, s, table);
                    if (rem > 0)
                    {
                        // Last block only: the final partial line, one step at a time.
                        uint t = Jump(s, (ulong) lines * LINE);
                        for (int i = 0; i < rem; i++)
                        {
                            t = (t * IA + IC) % IM;
                            buffer[bytes + i] = table[t];
                        }
                        buffer[bytes + rem] = (byte) '\n';
                        bytes += rem + 1;
                    }
                    turns[first].Wait(); // the turn of block b
                    Out.Write(buffer, 0, bytes);
                    turns[(b + 1) % n].Release();
                }
            });
        }
        foreach (var t in workers) t.Start();
        foreach (var t in workers) t.Join();
    }

    // BENCH_CPU (benchmark harness) when it holds a positive number, else the available processors.
    static int BenchCpu() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int n) && n > 0 ? n : Environment.ProcessorCount;

    public static void Main(string[] args)
    {
        long n = args.Length > 0 ? long.Parse(args[0]) : 1000;
        int threads = BenchCpu();
        Repeat(">ONE Homo sapiens alu\n", n * 2);
        var iub = SelectionTable("acgtBDHKMNRSVWY",
            new[] { 0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02 });
        uint seed = 42;
        Random(">TWO IUB ambiguity codes\n", seed, n * 3, iub, threads);
        seed = Jump(seed, (ulong) (n * 3));
        var homo = SelectionTable("acgt", new[] { 0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008 });
        Random(">THREE Homo sapiens frequency\n", seed, n * 5, homo, threads);
        Out.Flush();
    }
}
