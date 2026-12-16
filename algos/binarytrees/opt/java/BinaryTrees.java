// binarytrees, opt table (SPEC.md §5.4): the single's algorithm and trees (one Java object per node,
// new Node(), the node before its children, each tree dropped as soon as it is checked), with
// family 1 only: T standard threads (java.lang.Thread) take tasks one by one from an atomic counter
// (AtomicInteger). The tasks are the stretch tree, the long-lived tree (made and checked, then kept
// until the end of main), then blocks of about it / 8T trees of every depth, deepest first. Unlike
// the multi, no depth waits for the slowest thread of the one before, and the two big trees do not
// run alone on the main thread. T = BENCH_CPU, else the number of logical processors. No arena:
// Java's standard library has none (§5.4, family 7).

import java.lang.ref.Reference;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.atomic.AtomicInteger;
import java.util.concurrent.atomic.AtomicLongArray;

public final class BinaryTrees {
    static final class Node {
        Node left, right;
    }

    static Node make(int d) {
        Node n = new Node();
        if (d > 0) {
            n.left = make(d - 1);
            n.right = make(d - 1);
        }
        return n;
    }

    static long check(Node n) {
        return n.left == null ? 1 : 1 + check(n.left) + check(n.right);
    }

    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
            // unset or not a number: the number of processors
        }
        return Runtime.getRuntime().availableProcessors();
    }

    public static void main(String[] args) throws InterruptedException {
        int n = args.length > 0 ? Integer.parseInt(args[0]) : 21;
        int nt = threads();
        int minDepth = 4;
        int maxDepth = Math.max(minDepth + 2, n);
        int stretch = maxDepth + 1;
        int depths = (maxDepth - minDepth) / 2 + 1;

        long[] bigChecks = new long[2]; // the stretch tree's check, the long-lived tree's check
        Node[] longLived = new Node[1];
        AtomicLongArray checks = new AtomicLongArray(depths); // checks[k]: the trees of depth minDepth + 2k
        List<Runnable> tasks = new ArrayList<>();
        tasks.add(() -> bigChecks[0] = check(make(stretch)));
        tasks.add(() -> {
            longLived[0] = make(maxDepth);
            bigChecks[1] = check(longLived[0]);
        });
        for (int k = depths - 1; k >= 0; k--) {
            int d = minDepth + 2 * k, slot = k;
            long it = 1L << (maxDepth - d + minDepth);
            long block = Math.max(1, it / (8L * nt));
            for (long done = 0; done < it; done += block) {
                long count = Math.min(block, it - done);
                tasks.add(() -> {
                    long c = 0;
                    for (long i = 0; i < count; i++) {
                        c += check(make(d));
                    }
                    checks.addAndGet(slot, c);
                });
            }
        }

        AtomicInteger next = new AtomicInteger();
        Thread[] workers = new Thread[nt];
        for (int t = 0; t < nt; t++) {
            workers[t] = new Thread(() -> {
                for (int i = next.getAndIncrement(); i < tasks.size(); i = next.getAndIncrement()) {
                    tasks.get(i).run();
                }
            });
            workers[t].start();
        }
        for (Thread w : workers) {
            w.join();
        }

        System.out.print("stretch tree of depth " + stretch + "\t check: " + bigChecks[0] + "\n");
        for (int k = 0; k < depths; k++) {
            int d = minDepth + 2 * k;
            System.out.print((1L << (maxDepth - d + minDepth)) + "\t trees of depth " + d + "\t check: " + checks.get(k) + "\n");
        }
        System.out.print("long lived tree of depth " + maxDepth + "\t check: " + bigChecks[1] + "\n");
        Reference.reachabilityFence(longLived);
    }
}
