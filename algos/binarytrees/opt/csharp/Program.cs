// binary-trees, optimized table (see algos/OPT.md): the single-thread algorithm, with the trees
// of every depth cut into chunks run by Parallel.For (at most BENCH_CPU threads, dynamic
// chunks). .NET has no arena: each node stays a .NET object (default garbage collector).
using System.Text;

public static class Program
{
    sealed class Node
    {
        public Node Left, Right;
    }

    static Node BottomUp(int depth)
    {
        var n = new Node();
        if (depth > 0)
        {
            n.Left = BottomUp(depth - 1);
            n.Right = BottomUp(depth - 1);
        }
        return n;
    }

    static long Check(Node n) => n.Left == null ? 1 : 1 + Check(n.Left) + Check(n.Right);

    static int Threads() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int t) && t > 0 ? t : Environment.ProcessorCount;

    public static void Main(string[] args)
    {
        int n = args.Length > 0 ? int.Parse(args[0]) : 21;
        int nt = Threads();
        int minDepth = 4;
        int maxDepth = Math.Max(minDepth + 2, n);
        int stretch = maxDepth + 1;
        var output = new StringBuilder();
        output.Append($"stretch tree of depth {stretch}\t check: {Check(BottomUp(stretch))}\n");
        var longLived = BottomUp(maxDepth);
        int nd = (maxDepth - minDepth) / 2 + 1;
        var chunks = new List<(int k, long count)>();
        for (int k = 0; k < nd; k++)
        {
            long it = 1L << (maxDepth - (minDepth + 2 * k) + minDepth);
            long cs = Math.Max(1, it / (8L * nt));
            for (long done = 0; done < it; done += cs) chunks.Add((k, Math.Min(cs, it - done)));
        }
        var checks = new long[nd];
        Parallel.For(0, chunks.Count, new ParallelOptions { MaxDegreeOfParallelism = nt },
            () => new long[nd],
            (i, _, local) =>
            {
                var (k, count) = chunks[i];
                int depth = minDepth + 2 * k;
                long c = 0;
                for (long j = 0; j < count; j++) c += Check(BottomUp(depth));
                local[k] += c;
                return local;
            },
            local => { lock (checks) for (int k = 0; k < nd; k++) checks[k] += local[k]; });
        for (int k = 0; k < nd; k++)
        {
            int d = minDepth + 2 * k;
            output.Append($"{1L << (maxDepth - d + minDepth)}\t trees of depth {d}\t check: {checks[k]}\n");
        }
        output.Append($"long lived tree of depth {maxDepth}\t check: {Check(longLived)}\n");
        Console.Out.Write(output.ToString());
    }
}
