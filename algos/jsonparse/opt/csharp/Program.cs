// jsonparse, optimized table (see algos/OPT.md): the single-thread algorithm (single/README.md),
// with the ten parses and walks (independent rounds) run by Parallel.For (at most BENCH_CPU
// threads); the totals of the last round are printed; C# version: System.Text.Json.Nodes trees.
// Builds the document of n records (single/README.md), writes it once, then parses the text 10
// times into a tree and walks each tree; prints the size of the text and the totals of the last
// walk.
using System;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.Json.Nodes;

class JsonParse
{
    static readonly JsonSerializerOptions Options = new JsonSerializerOptions { Encoder = JavaScriptEncoder.UnsafeRelaxedJsonEscaping };

    static ulong state;

    static ulong Next()
    {
        unchecked { state = state * 6364136223846793005UL + 1442695040888963407UL; }
        return state >> 33;
    }

    static JsonObject Record(ulong i)
    {
        var r = new JsonObject();
        r["active"] = Next() % 2 == 0;
        r["big"] = (long)(Next() % 1000000007) * 1000;
        r["id"] = (long)i;
        r["name"] = "user-" + Next() % 1000000;
        r["nested"] = new JsonObject { ["depth"] = new JsonObject { ["value"] = (long)(i % 1000) } };
        r["note"] = i % 16 == 0 ? "line\n\"quoted\"\\end" : "note " + i;
        var scores = new JsonArray();
        for (int k = 0; k < 4; k++) scores.Add((double)(2 * (Next() % 200000) + 1) / 4.0);
        r["scores"] = scores;
        ulong count = Next() % 4;
        var tags = new JsonArray();
        for (ulong k = 0; k < count; k++) tags.Add("t" + Next() % 50);
        r["tags"] = tags;
        return r;
    }

    static JsonObject Build(ulong n)
    {
        state = 42;
        var records = new JsonArray();
        for (ulong i = 0; i < n; i++) records.Add(Record(i));
        return new JsonObject { ["count"] = (long)n, ["records"] = records };
    }

    ulong objects, arrays, strings, stringBytes, trues;
    long integers, quarters;

    void Visit(JsonNode v)
    {
        switch (v)
        {
            case JsonObject o:
                objects++;
                foreach (var e in o)
                {
                    stringBytes += (ulong)e.Key.Length;
                    Visit(e.Value);
                }
                break;
            case JsonArray a:
                arrays++;
                foreach (var e in a) Visit(e);
                break;
            case JsonValue x:
                switch (x.GetValueKind())
                {
                    case JsonValueKind.String:
                        strings++;
                        stringBytes += (ulong)x.GetValue<string>().Length;
                        break;
                    case JsonValueKind.Number:
                        if (x.TryGetValue(out long l)) integers += l;
                        else quarters += (long)(x.GetValue<double>() * 4.0);
                        break;
                    case JsonValueKind.True:
                        trues++;
                        break;
                }
                break;
        }
    }

    static void Main(string[] args)
    {
        ulong n = args.Length > 0 ? ulong.Parse(args[0]) : 1000;
        byte[] text = JsonSerializer.SerializeToUtf8Bytes(Build(n), Options);
        var last = new JsonParse();
        int nt = int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int t) && t > 0 ? t : Environment.ProcessorCount;
        System.Threading.Tasks.Parallel.For(0, 10, new System.Threading.Tasks.ParallelOptions { MaxDegreeOfParallelism = nt }, round =>
        {
            var w = new JsonParse();
            w.Visit(JsonNode.Parse(text));
            if (round == 9) last = w;
        });
        Console.WriteLine("bytes=" + text.Length + " objects=" + last.objects + " arrays=" + last.arrays + " strings=" + last.strings
            + " stringBytes=" + last.stringBytes + " trues=" + last.trues + " integers=" + last.integers + " quarters=" + last.quarters);
    }
}
