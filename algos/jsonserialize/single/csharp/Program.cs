// jsonserialize, single-threaded, the plain algorithm of the single-thread table (see single/README.md),
// C# version: System.Text.Json.Nodes trees.
// 10 times, builds the document of n records (single/README.md) and writes
// it in compact form; prints the size and the CRC-32 (IEEE) of the last text.
using System;
using System.Text.Encodings.Web;
using System.Text.Json;
using System.Text.Json.Nodes;

class JsonSerialize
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

    static void Main(string[] args)
    {
        ulong n = args.Length > 0 ? ulong.Parse(args[0]) : 1000;
        byte[] text = new byte[0];
        for (int round = 0; round < 10; round++) text = JsonSerializer.SerializeToUtf8Bytes(Build(n), Options);
        var table = new uint[256];
        for (uint k = 0; k < 256; k++)
        {
            uint c = k;
            for (int j = 0; j < 8; j++) c = (c & 1) != 0 ? 0xEDB88320u ^ (c >> 1) : c >> 1;
            table[k] = c;
        }
        uint crc = 0xFFFFFFFFu;
        foreach (byte b in text) crc = table[(crc ^ b) & 0xFF] ^ (crc >> 8);
        Console.WriteLine("bytes=" + text.Length + " crc32=" + (crc ^ 0xFFFFFFFFu));
    }
}
