// jsonparse, single-threaded, the plain algorithm of the single-thread table (see single/README.md),
// Java version: Jackson trees (JsonNode).
// Builds the document of n records (single/README.md), writes it once,
// then parses the text 10 times into a tree and walks each tree; prints the size of the text and
// the totals of the last walk.
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import com.fasterxml.jackson.databind.node.ArrayNode;
import com.fasterxml.jackson.databind.node.ObjectNode;

import java.util.Iterator;
import java.util.Map;

public class JsonParseSingle {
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

    long objects, arrays, strings, stringBytes, trues, integers, quarters;

    void visit(JsonNode v) {
        if (v.isObject()) {
            objects++;
            for (Iterator<Map.Entry<String, JsonNode>> it = v.fields(); it.hasNext();) {
                Map.Entry<String, JsonNode> e = it.next();
                stringBytes += e.getKey().length();
                visit(e.getValue());
            }
        } else if (v.isArray()) {
            arrays++;
            for (JsonNode e : v) {
                visit(e);
            }
        } else if (v.isTextual()) {
            strings++;
            stringBytes += v.textValue().length();
        } else if (v.isIntegralNumber()) {
            integers += v.longValue();
        } else if (v.isNumber()) {
            quarters += (long) (v.doubleValue() * 4.0);
        } else if (v.isBoolean() && v.booleanValue()) {
            trues++;
        }
    }

    public static void main(String[] args) throws Exception {
        long n = args.length > 0 ? Long.parseLong(args[0]) : 1000;
        byte[] text = MAPPER.writeValueAsBytes(build(n));
        JsonParseSingle last = new JsonParseSingle();
        for (int round = 0; round < 10; round++) {
            JsonParseSingle w = new JsonParseSingle();
            w.visit(MAPPER.readTree(text));
            last = w;
        }
        System.out.println("bytes=" + text.length + " objects=" + last.objects + " arrays=" + last.arrays + " strings=" + last.strings
                + " stringBytes=" + last.stringBytes + " trues=" + last.trues + " integers=" + last.integers + " quarters=" + last.quarters);
    }
}
