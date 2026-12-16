// spectral-norm, opt table (SPEC.md §5.4, annex A.13): the single's algorithm (A(i, j) divided for
// each element, one scalar sum per row in the order j = 0 … n-1) and its vectors u, v, tmp, with two
// families. Family 1: the T = BENCH_CPU System.Threading.Thread are created once instead of once per
// product; each keeps the multi's block of contiguous rows [n*t/T, n*(t+1)/T) for the 40 products,
// writes its rows straight into the output vector, then waits for the other threads at a standard
// barrier (System.Threading.Barrier) before the next product. Family 4: A(i, j) is inlined on
// request (AggressiveInlining, -12 % in the earlier C# program, JOURNAL.md). The dot products and the
// output are computed on the main thread as in the single, so the result does not depend on T; it is
// printed with 9 decimals ("F9" rounds the exact binary value since .NET Core 3.0, SPEC.md §4.7).

using System.Globalization;
using System.Runtime.CompilerServices;

public static class Program
{
    // int, as C: (i+j)(i+j+1) overflows past n = 23170, far above the sizes of bench-sizes.txt.
    [MethodImpl(MethodImplOptions.AggressiveInlining)]
    static double A(int i, int j) => 1.0 / ((i + j) * (i + j + 1) / 2 + i + 1);

    // T: BENCH_CPU when it holds a positive integer, else the number of logical processors.
    static int Threads() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), NumberStyles.Integer, CultureInfo.InvariantCulture, out int t) && t > 0
            ? t
            : Environment.ProcessorCount;

    // The rows i in [from, to) of A·v, or of Aᵗ·v if transposed, into output.
    static void Rows(double[] v, double[] output, int from, int to, bool transposed)
    {
        for (int i = from; i < to; i++)
        {
            double s = 0.0;
            if (transposed)
            {
                for (int j = 0; j < v.Length; j++) s += A(j, i) * v[j];
            }
            else
            {
                for (int j = 0; j < v.Length; j++) s += A(i, j) * v[j];
            }
            output[i] = s;
        }
    }

    public static void Main(string[] args)
    {
        int n = args.Length > 0 ? int.Parse(args[0], CultureInfo.InvariantCulture) : 5500;
        int nt = Threads();
        double[] u = new double[n], v = new double[n], tmp = new double[n];
        Array.Fill(u, 1.0);
        // Each product's writes are visible to the next one's reads: SignalAndWait is a full fence.
        using var barrier = new Barrier(nt);
        var workers = new Thread[nt];
        for (int t = 0; t < nt; t++)
        {
            int from = (int)((long)n * t / nt), to = (int)((long)n * (t + 1) / nt);
            workers[t] = new Thread(() =>
            {
                for (int r = 0; r < 10; r++)
                {
                    Rows(u, tmp, from, to, false);
                    barrier.SignalAndWait();
                    Rows(tmp, v, from, to, true);
                    barrier.SignalAndWait();
                    Rows(v, tmp, from, to, false);
                    barrier.SignalAndWait();
                    Rows(tmp, u, from, to, true);
                    barrier.SignalAndWait();
                }
            });
            workers[t].Start();
        }
        foreach (var w in workers) w.Join();
        double vbv = 0.0, vv = 0.0;
        for (int i = 0; i < n; i++)
        {
            vbv += u[i] * v[i];
            vv += v[i] * v[i];
        }
        Console.Out.Write(Math.Sqrt(vbv / vv).ToString("F9", CultureInfo.InvariantCulture) + "\n");
    }
}
