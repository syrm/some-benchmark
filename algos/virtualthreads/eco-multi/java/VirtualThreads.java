// virtualthreads, eco-multi table (SPEC.md, annex A.15). Java's light tasks are in its standard
// library (§6.4 names no library for Java: level 1), and A.15 fixes the calls of each language, so
// this is the program of the multi table (multi/java): main starts n virtual threads
// (Thread.ofVirtual().start), kept in an array, all alive together; thread i waits until a closed
// latch opens, a CountDownLatch(1), then adds i to a shared atomic sum (AtomicLong). Once the n
// threads are started, main opens the latch (countDown), joins each thread in order and prints the
// sum. Default runtime: the scheduler of the virtual threads takes its number of carrier threads
// from the processors the JVM sees (-XX:ActiveProcessorCount, set by the bench from BENCH_CPU); the
// program does not read BENCH_CPU.

import java.util.concurrent.CountDownLatch;
import java.util.concurrent.atomic.AtomicLong;

public final class VirtualThreads {
    static final CountDownLatch latch = new CountDownLatch(1);
    static final AtomicLong sum = new AtomicLong();

    static void task(long i) {
        try {
            latch.await();
        } catch (InterruptedException e) {
            throw new IllegalStateException(e);
        }
        sum.addAndGet(i);
    }

    public static void main(String[] args) throws InterruptedException {
        int n = args.length > 0 ? Integer.parseInt(args[0]) : 1_000_000;
        Thread[] threads = new Thread[n];
        for (int i = 0; i < n; i++) {
            long index = i;
            threads[i] = Thread.ofVirtual().start(() -> task(index));
        }
        latch.countDown();
        for (Thread thread : threads) {
            thread.join();
        }
        System.out.println("virtual threads: " + n + ", sum: " + sum.get());
    }
}
