import java.math.BigDecimal;
import java.math.BigInteger;
import java.math.MathContext;
import java.math.RoundingMode;

/** Same workload as examples/bignums/src/Calculations.tenor, using java.math. */
public class Calculations {
    static long digitSum(String t) {
        long s = 0;
        for (int i = 0; i < t.length(); i++) s += t.charAt(i) - '0';
        return s;
    }

    static String tail(String t, int n) {
        return t.substring(t.length() - n);
    }

    public static void main(String[] args) {
        long start = System.nanoTime();
        BigInteger f = BigInteger.ONE;
        for (int k = 2; k <= 6000; k++) f = f.multiply(BigInteger.valueOf(k));
        String ft = f.toString();
        System.out.println("6000!: " + ft.length() + " digits, sum " + digitSum(ft));
        BigInteger a = BigInteger.ZERO, b = BigInteger.ONE;
        for (int k = 0; k < 100000; k++) {
            BigInteger c = a.add(b);
            a = b;
            b = c;
        }
        String fibt = a.toString();
        System.out.println("fib(100000): " + fibt.length() + " digits, last " + tail(fibt, 20));
        MathContext mc = new MathContext(1010, RoundingMode.HALF_EVEN);
        BigDecimal two = new BigDecimal("2");
        BigDecimal x = new BigDecimal("1.4");
        for (int k = 0; k < 12; k++) x = x.add(two.divide(x, mc), mc).divide(two, mc);
        String rt = x.setScale(1000, RoundingMode.DOWN).toString();
        System.out.println("sqrt(2): " + rt.substring(0, 12) + " ... " + tail(rt, 20));
        BigDecimal e = BigDecimal.ONE, term = BigDecimal.ONE;
        for (int k = 1; k < 460; k++) {
            term = term.divide(new BigDecimal(BigInteger.valueOf(k), 0), mc);
            e = e.add(term, mc);
        }
        String et = e.setScale(1000, RoundingMode.DOWN).toString();
        System.out.println("e: " + et.substring(0, 12) + " ... " + tail(et, 20));
        System.err.println("time (ms): " + (System.nanoTime() - start) / 1000000);
    }
}
