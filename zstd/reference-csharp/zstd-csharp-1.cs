// Reference of examples/zstd in C#: the same corpora and work as reference/zstd-clang.c, with the
// reference implementation libzstd called through P/Invoke (contexts reused, one frame per corpus with
// its content size and checksum). The corpora are generated in C#. Arguments: corpus size in MiB
// (default 8), number of timed runs (default 10). Standard output: corpus checksums and round trip
// checks; standard error: sizes, ratios and best throughputs (MB = 10^6 bytes).
using System.Diagnostics;
using System.Runtime.InteropServices;
using System.Text;

static class Zstd
{
    private const string Library = "libzstd";
    public const int CompressionLevel = 100;
    public const int ChecksumFlag = 201;

    [DllImport(Library)] public static extern nuint ZSTD_compressBound(nuint size);
    [DllImport(Library)] public static extern nint ZSTD_createCCtx();
    [DllImport(Library)] public static extern nuint ZSTD_freeCCtx(nint context);
    [DllImport(Library)] public static extern nuint ZSTD_CCtx_setParameter(nint context, int parameter, int value);
    [DllImport(Library)] public static extern nuint ZSTD_compress2(nint context, byte[] target, nuint capacity, byte[] source, nuint size);
    [DllImport(Library)] public static extern nint ZSTD_createDCtx();
    [DllImport(Library)] public static extern nuint ZSTD_freeDCtx(nint context);
    [DllImport(Library)] public static extern nuint ZSTD_decompressDCtx(nint context, byte[] target, nuint capacity, byte[] source, nuint size);
    [DllImport(Library)] public static extern uint ZSTD_isError(nuint code);
    [DllImport(Library)] public static extern nint ZSTD_getErrorName(nuint code);
}

public static class Program
{
    private static ulong state = 0x9E3779B97F4A7C15UL;

    private static ulong Next()
    {
        state = unchecked(state * 6364136223846793005UL + 1442695040888963407UL);
        return state >> 33;
    }

    private static readonly byte[][] Words = Bytes("the", "of", "and", "to", "in", "a", "is", "that", "for", "it", "as", "was", "with",
        "be", "by", "on", "not", "he", "this", "are", "or", "his", "from", "at", "which", "but", "have", "an", "had", "they", "you",
        "were", "their", "one", "all", "we", "can", "her", "has", "there", "been", "if", "more", "when", "will", "would", "who", "so",
        "no", "compression", "stream", "window", "literal", "sequence", "offset", "entropy", "table", "state", "decoder", "encoder",
        "frame", "block", "Huffman", "checksum");

    private static readonly byte[][] Tags = Bytes("alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta", "iota",
        "kappa", "lambda", "mu", "nu", "xi", "omicron", "pi");

    private static byte[][] Bytes(params string[] strings) => strings.Select(Encoding.ASCII.GetBytes).ToArray();

    private static byte[] Text(int size)
    {
        var output = new byte[size];
        int p = 0;
        ulong column = 0, left = 0;
        bool capital = true;
        while (p < size)
        {
            if (left == 0)
            {
                left = 4 + Next() % 16;
                capital = true;
            }
            ulong r = Next();
            byte[] w = Words[(int)(((r & 63) * ((r >> 6) & 63)) >> 6)];
            if ((r >> 12) % 16 == 0) w = Encoding.ASCII.GetBytes(((r >> 16) % 100000).ToString());
            for (int i = 0; i < w.Length && p < size; i++)
            {
                byte c = w[i];
                if (i == 0 && capital && c >= 97) c -= 32;
                output[p++] = c;
            }
            capital = false;
            column += (ulong)w.Length;
            left--;
            if (left == 0 && p < size)
            {
                output[p++] = 46;
                column++;
            }
            if (p < size)
            {
                if (column >= 72)
                {
                    output[p] = 10;
                    column = 0;
                }
                else
                {
                    output[p] = 32;
                    column++;
                }
                p++;
            }
        }
        return output;
    }

    private static void Put(byte[] b, int p, ulong v, int n)
    {
        for (int i = 0; i < n; i++) b[p + i] = (byte)(v >> (8 * i));
    }

    private static byte[] Binary(int size)
    {
        var output = new byte[size];
        ulong time = 1700000000, value = 1UL << 31;
        for (int i = 0; i < size / 32; i++)
        {
            int p = i * 32;
            ulong r = Next();
            time += r % 1000;
            value = unchecked(value + (r >> 10) % 201 - 100);
            Put(output, p, (ulong)i, 4);
            Put(output, p + 4, time, 4);
            Put(output, p + 8, value, 4);
            Put(output, p + 12, ((r >> 18) % 8) * 257, 2);
            Put(output, p + 14, 1UL << (int)((r >> 21) % 4), 2);
            byte[] tag = Tags[(int)((r >> 23) % 16)];
            for (int k = 0; k < tag.Length && k < 8; k++) output[p + 16 + k] = tag[k];
            if ((r >> 27) % 2 == 0)
            {
                Put(output, p + 24, Next(), 4);
                Put(output, p + 28, Next(), 4);
            }
        }
        return output;
    }

    private static ulong Fnv(byte[] b)
    {
        ulong h = 0xCBF29CE484222325UL;
        foreach (byte c in b) h = unchecked((h ^ c) * 0x100000001B3UL);
        return h;
    }

    private static void Run(string name, byte[] data, int runs)
    {
        nuint size = (nuint)data.Length;
        Console.WriteLine($"{name}: {data.Length} bytes, fnv {Fnv(data):x16}");
        var back = new byte[data.Length];
        var z = new byte[(int)Zstd.ZSTD_compressBound(size)];
        nint d = Zstd.ZSTD_createDCtx();
        for (int level = 1; level <= 3; level += 2)
        {
            nint c = Zstd.ZSTD_createCCtx();
            Zstd.ZSTD_CCtx_setParameter(c, Zstd.CompressionLevel, level);
            Zstd.ZSTD_CCtx_setParameter(c, Zstd.ChecksumFlag, 1);
            nuint zn = Zstd.ZSTD_compress2(c, z, (nuint)z.Length, data, size);
            long bestC = long.MaxValue, bestD = long.MaxValue;
            for (int k = 0; k < runs; k++)
            {
                long t0 = Stopwatch.GetTimestamp();
                zn = Zstd.ZSTD_compress2(c, z, (nuint)z.Length, data, size);
                bestC = Math.Min(bestC, Stopwatch.GetTimestamp() - t0);
            }
            if (Zstd.ZSTD_isError(zn) != 0)
            {
                Console.Error.WriteLine(Marshal.PtrToStringAnsi(Zstd.ZSTD_getErrorName(zn)));
                Environment.Exit(1);
            }
            nuint n = Zstd.ZSTD_decompressDCtx(d, back, size, z, zn);
            for (int k = 0; k < runs; k++)
            {
                long t0 = Stopwatch.GetTimestamp();
                n = Zstd.ZSTD_decompressDCtx(d, back, size, z, zn);
                bestD = Math.Min(bestD, Stopwatch.GetTimestamp() - t0);
            }
            bool ok = n == size && back.AsSpan().SequenceEqual(data);
            Console.WriteLine($"  level {level}: round trip {(ok ? "ok" : "FAILED")}");
            double megabytes = data.Length / 1e6;
            Console.Error.WriteLine(FormattableString.Invariant(
                $"cs {name} level {level}: {data.Length} -> {(ulong)zn} bytes, ratio {data.Length / (double)zn:F3}, compress {megabytes * Stopwatch.Frequency / bestC:F1} MB/s, decompress {megabytes * Stopwatch.Frequency / bestD:F1} MB/s"));
            Zstd.ZSTD_freeCCtx(c);
        }
        Zstd.ZSTD_freeDCtx(d);
    }

    public static void Main(string[] args)
    {
        int size = (args.Length > 0 ? int.Parse(args[0]) : 8) * 1048576;
        int runs = args.Length > 1 ? int.Parse(args[1]) : 10;
        Run("text", Text(size), runs);
        Run("binary", Binary(size), runs);
    }
}
