// jsonserialize, optimized table (see algos/OPT.md): the single-thread algorithm
// (single/README.md), with the ten builds and writes (independent rounds) run by a fixed pool of
// BENCH_CPU threads (ExecutorService); the text of the last round is checked; Java version: Jackson
// trees (ObjectNode). 10 times, builds the document of n records (single/README.md) and writes it
// in compact form; prints the size and the CRC-32 (IEEE) of the last text.
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;
import java.util.ArrayList;
import java.util.List;
import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;
import java.util.concurrent.Future;

public class JsonSerialize {
    static final ObjectMapper MAPPER = new ObjectMapper();

    long state;   // one generator per document being built

    long next() {
        state = state * 6364136223846793005L + 1442695040888963407L;
        return state >>> 33;
    }

    ObjectNode record(long i) {
        ObjectNode r = MAPPER.createObjectNode();
        r.put("active", next() % 2 == 0);
        r.put("big", (next() % 1000000007L) * 1000);
        r.put("id", i);
        r.put("name", "user-" + next() % 1000000);
        ObjectNode nested = r.putObject("nested");
        nested.putObject("depth").put("value", i % 1000);
        r.put("note", i % 16 == 0 ? "line\n\"quoted\"\\end" : "note " + i);
        ArrayNode scores = r.putArray("scores");
        for (int k = 0; k < 4; k++) {
            scores.add((double) (2 * (next() % 200000) + 1) / 4.0);
        }
        long count = next() % 4;
        ArrayNode tags = r.putArray("tags");
        for (long k = 0; k < count; k++) {
            tags.add("t" + next() % 50);
        }
        return r;
    }

    static ObjectNode build(long n) {
        JsonSerialize g = new JsonSerialize();
        g.state = 42;
        ObjectNode root = MAPPER.createObjectNode();
        root.put("count", n);
        ArrayNode records = root.putArray("records");
        for (long i = 0; i < n; i++) {
            records.add(g.record(i));
        }
        return root;
    }

    static int threads() {
        try {
            int t = Integer.parseInt(System.getenv("BENCH_CPU"));
            if (t > 0) return t;
        } catch (NumberFormatException e) {
        }
        return Runtime.getRuntime().availableProcessors();
    }

    public static void main(String[] args) throws Exception {
        long n = args.length > 0 ? Long.parseLong(args[0]) : 1000;
        ExecutorService pool = Executors.newFixedThreadPool(threads());
        List<Future<byte[]>> rounds = new ArrayList<>();
        for (int round = 0; round < 10; round++) rounds.add(pool.submit(() -> MAPPER.writeValueAsBytes(build(n))));
        byte[] text = new byte[0];
        for (Future<byte[]> f : rounds) text = f.get();
        pool.shutdown();
        java.util.zip.CRC32 crc = new java.util.zip.CRC32();
        crc.update(text);
        System.out.println("bytes=" + text.length + " crc32=" + crc.getValue());
    }
}
