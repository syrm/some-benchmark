// reverse-complement, optimized table (see algos/OPT.md): the algorithm of the multi-thread table,
// the single-thread algorithm, whose complement of each sequence is split into BENCH_CPU contiguous
// runs of output lines, run by a fixed pool of BENCH_CPU threads (ExecutorService) for every
// sequence; reading, gathering and writing stay on the main thread.

import java.io.FileDescriptor;
import java.io.FileOutputStream;
import java.io.IOException;
import java.io.OutputStream;

import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.Callable;
import java.util.concurrent.ExecutionException;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public final class RevComp {
    static final int LINE = 60;
    static final byte[] COMP = new byte[256];

    static void fill(byte[] seq, int len, byte[] out, int first, int last) {
        for (int l = first; l < last; l++) {
            int end = Math.min((l + 1) * LINE, len);
            for (int i = l * LINE; i < end; i++) out[i + l] = COMP[seq[len - 1 - i] & 0xff];
            out[end + l] = '\n';
        }
    }

    static final ExecutorService POOL = Executors.newFixedThreadPool(threads());

    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
        }
        return Runtime.getRuntime().availableProcessors();
    }

    static void flush(OutputStream out, byte[] seq, int len) throws IOException {
        int lines = (len + LINE - 1) / LINE;
        byte[] buffer = new byte[len + lines];
        int nt = threads();
        List<Callable<Object>> parts = new ArrayList<>(nt);
        for (int t = 0; t < nt; t++) {
            int first = lines * t / nt, last = lines * (t + 1) / nt;
            parts.add(Executors.callable(() -> fill(seq, len, buffer, first, last)));
        }
        try {
            for (Future<Object> f : POOL.invokeAll(parts)) f.get();
        } catch (InterruptedException | ExecutionException e) {
            throw new IOException(e);
        }
        out.write(buffer);
    }

    public static void main(String[] args) throws IOException {
        for (int i = 0; i < 256; i++) COMP[i] = (byte) i;
        String from = "ACBDGHKMNSRUTWVYacbdghkmnsrutwvy", to = "TGVHCDMKNSYAAWBRTGVHCDMKNSYAAWBR";
        for (int i = 0; i < from.length(); i++) COMP[from.charAt(i)] = (byte) to.charAt(i);
        byte[] input = System.in.readAllBytes();
        OutputStream out = new FileOutputStream(FileDescriptor.out);
        byte[] seq = new byte[input.length];
        int len = 0;
        boolean started = false;
        for (int pos = 0; pos < input.length;) {
            int end = pos;
            while (end < input.length && input[end] != '\n') end++;
            if (input[pos] == '>') {
                if (started) flush(out, seq, len);
                started = true;
                len = 0;
                out.write(input, pos, Math.min(end + 1, input.length) - pos);
            } else {
                System.arraycopy(input, pos, seq, len, end - pos);
                len += end - pos;
            }
            pos = end + 1;
        }
        if (started) flush(out, seq, len);
        out.flush();
        POOL.shutdown();
    }
}
