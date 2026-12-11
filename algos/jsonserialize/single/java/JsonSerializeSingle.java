// jsonserialize, single-threaded, the plain algorithm of the single-thread table (see single/README.md),
// Java version: Jackson trees (ObjectNode).
// 10 times, builds the document of n records (single/README.md) and writes
// it in compact form; prints the size and the CRC-32 (IEEE) of the last text.
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;

public class JsonSerializeSingle {
    static final ObjectMapper MAPPER = new ObjectMapper();

    static long state;

    static long next() {
        state = state * 6364136223846793005L + 1442695040888963407L;
        return state >>> 33;
    }

    static ObjectNode record(long i) {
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
        state = 42;
        ObjectNode root = MAPPER.createObjectNode();
        root.put("count", n);
        ArrayNode records = root.putArray("records");
        for (long i = 0; i < n; i++) {
            records.add(record(i));
        }
        return root;
    }

    public static void main(String[] args) throws Exception {
        long n = args.length > 0 ? Long.parseLong(args[0]) : 1000;
        byte[] text = new byte[0];
        for (int round = 0; round < 10; round++) {
            text = MAPPER.writeValueAsBytes(build(n));
        }
        java.util.zip.CRC32 crc = new java.util.zip.CRC32();
        crc.update(text);
        System.out.println("bytes=" + text.length + " crc32=" + crc.getValue());
    }
}
