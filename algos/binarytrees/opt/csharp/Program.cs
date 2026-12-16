// binarytrees, opt table (SPEC.md §5.4): the single's algorithm and trees (one .NET object per node,
// new Node(), the node before its children, each tree dropped as soon as it is checked), with
// family 1 only: T standard threads (System.Threading.Thread) take tasks one by one from an atomic
// counter (Interlocked). The tasks are the stretch tree, the long-lived tree (made and checked, then
// kept until the end of Main), then blocks of about it / 8T trees of every depth, deepest first.
// Unlike the multi, no depth waits for the slowest thread of the one before, and the two big trees
// do not run alone on the main thread. T = BENCH_CPU, else the number of logical processors. No
// arena: .NET's standard library has none (§5.4, family 7).

public static class Program
{
    sealed class Node
    {
        public Node Left, Right;
    }

    static Node Make(int d)
    {
        var n = new Node();
        if (d > 0)
        {
            n.Left = Make(d - 1);
            n.Right = Make(d - 1);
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
        int depths = (maxDepth - minDepth) / 2 + 1;

        long stretchCheck = 0, longLivedCheck = 0;
        Node longLived = null;
        var checks = new long[depths]; // checks[k]: the trees of depth minDepth + 2k
        var tasks = new List<Action>
        {
            () => stretchCheck = Check(Make(stretch)),
            () =>
            {
                longLived = Make(maxDepth);
                longLivedCheck = Check(longLived);
            },
        };
        for (int k = depths - 1; k >= 0; k--)
        {
            int d = minDepth + 2 * k, slot = k;
            long it = 1L << (maxDepth - d + minDepth);
            long block = Math.Max(1, it / (8L * nt));
            for (long done = 0; done < it; done += block)
            {
                long count = Math.Min(block, it - done);
                tasks.Add(() =>
                {
                    long c = 0;
                    for (long i = 0; i < count; i++)
                    {
                        c += Check(Make(d));
                    }
                    Interlocked.Add(ref checks[slot], c);
                });
            }
        }

        int next = 0;
        var workers = new Thread[nt];
        for (int t = 0; t < nt; t++)
        {
            workers[t] = new Thread(() =>
            {
                for (int i = Interlocked.Increment(ref next) - 1; i < tasks.Count; i = Interlocked.Increment(ref next) - 1)
                {
                    tasks[i]();
                }
            });
            workers[t].Start();
        }
        foreach (var w in workers)
        {
            w.Join();
        }

        Console.Write($"stretch tree of depth {stretch}\t check: {stretchCheck}\n");
        for (int k = 0; k < depths; k++)
        {
            int d = minDepth + 2 * k;
            Console.Write($"{1L << (maxDepth - d + minDepth)}\t trees of depth {d}\t check: {checks[k]}\n");
        }
        Console.Write($"long lived tree of depth {maxDepth}\t check: {longLivedCheck}\n");
        GC.KeepAlive(longLived);
    }
}
