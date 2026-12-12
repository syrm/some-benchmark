// bignums, optimized table (see algos/OPT.md): the single-thread algorithm, with the 4r
// computations (four per round, every round independent) run by a fixed pool of BENCH_CPU threads
// (ExecutorService); the lines of the last round are printed. As in the single-thread table: 6000!,
// fib(100000), sqrt(2) and e to 1000 decimals on multiprecision integers (Newton and a fixed-point
// series), each converted to decimal text, the whole repeated r times, with the multiprecision
// integers of the standard library (java.math.BigInteger).

import java.math.BigInteger;

import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.TimeUnit;
import java.util.function.Supplier;

public final class Bignums {
    static String decimals(String name, String t) {
        return name + ": " + t.charAt(0) + "." + t.substring(1, 11) + " ... " + t.substring(t.length() - 20);
    }

    static String factorial() {
        BigInteger f = BigInteger.ONE;
        for (long k = 2; k <= 6000; k++) f = f.multiply(BigInteger.valueOf(k));
        String t = f.toString();
        long sum = 0;
        for (int i = 0; i < t.length(); i++) sum += t.charAt(i) - '0';
        return "6000!: " + t.length() + " digits, sum " + sum;
    }

    static String fibonacci() {
        BigInteger a = BigInteger.ZERO, b = BigInteger.ONE;
        for (int k = 0; k < 100000; k++) {
            BigInteger c = a.add(b);
            a = b;
            b = c;
        }
        String t = a.toString();
        return "fib(100000): " + t.length() + " digits, last " + t.substring(t.length() - 20);
    }

    static String sqrt2() {
        BigInteger s = BigInteger.TEN.pow(2000).multiply(BigInteger.TWO);
        BigInteger x = BigInteger.TEN.pow(999).multiply(BigInteger.valueOf(14));
        for (int k = 0; k < 12; k++) x = x.add(s.divide(x)).divide(BigInteger.TWO);
        return decimals("sqrt(2)", x.toString());
    }

    static String euler() {
        BigInteger term = BigInteger.TEN.pow(1010), e = term;
        for (long k = 1; k < 460; k++) {
            term = term.divide(BigInteger.valueOf(k));
            e = e.add(term);
        }
        e = e.divide(BigInteger.TEN.pow(10));
        return decimals("e", e.toString());
    }

    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
        }
        return Runtime.getRuntime().availableProcessors();
    }

    public static void main(String[] args) {
        int r = args.length > 0 ? Integer.parseInt(args[0]) : 1;
        List<Supplier<String>> jobs = List.of(Bignums::factorial, Bignums::fibonacci, Bignums::sqrt2, Bignums::euler);
        String[] lines = new String[4];
        ExecutorService pool = Executors.newFixedThreadPool(threads());
        for (int j = 0; j < 4 * r; j++) {
            int job = j;
            pool.execute(() -> {
                String line = jobs.get(job % 4).get();
                if (job / 4 == r - 1) lines[job % 4] = line;
            });
        }
        pool.shutdown();
        try {
            pool.awaitTermination(1, TimeUnit.DAYS);
        } catch (InterruptedException e) {
            throw new IllegalStateException(e);
        }
        StringBuilder out = new StringBuilder();
        for (String l : lines) out.append(l).append('\n');
        System.out.print(out);
        System.out.flush();
    }
}
