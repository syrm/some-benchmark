// revcomp, opt table (SPEC.md §5.4, annex A.12): the single program's algorithm and structure (the
// whole input read into one array, Console.OpenStandardInput copied into a MemoryStream, each
// sequence compacted in place after its header line, one COMP lookup per nucleotide read from the
// end, each sequence written in one write), with standard threads in a free split (family 1) and
// processing overlapped with the splitting into lines, which opt allows: once a sequence is
// complete, a thread fills and writes it, with its header, while the main thread compacts the next
// one; that thread is joined before the next one starts, so the output keeps the input's order. The
// output lines of a sequence are split into contiguous runs, one per thread, the calling one taking
// the last. At most T = BENCH_CPU (else the number of logical processors) threads compute: T-1
// fill a sequence while the main thread compacts the next, T fill the last one; with one,
// everything runs in turn on the main thread. No other family applies: no structure to lay out,
// nothing to inline (one call per run of lines), no boxing.

public static class Program
{
    const int LINE = 60;
    static readonly byte[] Comp = new byte[256];
    static readonly Stream Out = Console.OpenStandardOutput();

    // Output lines first..last-1 of the reverse complement of the sequence seq[off..off+len).
    static void Fill(byte[] seq, int off, int len, byte[] output, int first, int last)
    {
        for (int l = first; l < last; l++)
        {
            int end = Math.Min(LINE * (l + 1), len);
            for (int i = LINE * l; i < end; i++)
            {
                output[i + l] = Comp[seq[off + len - 1 - i]];
            }
            output[end + l] = (byte)'\n';
        }
    }

    static int Threads() =>
        int.TryParse(Environment.GetEnvironmentVariable("BENCH_CPU"), out int t) && t > 0 ? t : Environment.ProcessorCount;

    // Writes the header seq[header..off), then the reverse complement of seq[off..off+len) filled by
    // nt threads, the calling one included.
    static void Flush(byte[] seq, int header, int off, int len, int nt)
    {
        int lines = (len + LINE - 1) / LINE;
        byte[] output = new byte[len + lines];
        var workers = new Thread[nt - 1];
        for (int t = 0; t < nt - 1; t++)
        {
            int first = (int)((long)lines * t / nt), last = (int)((long)lines * (t + 1) / nt);
            workers[t] = new Thread(() => Fill(seq, off, len, output, first, last));
            workers[t].Start();
        }
        Fill(seq, off, len, output, (int)((long)lines * (nt - 1) / nt), lines);
        foreach (var w in workers) w.Join();
        Out.Write(seq, header, off - header);
        Out.Write(output, 0, output.Length);
    }

    // Flush on a new thread; a method of its own, so that Main captures none of its locals.
    static Thread StartFlush(byte[] seq, int header, int off, int len, int nt)
    {
        var thread = new Thread(() => Flush(seq, header, off, len, nt));
        thread.Start();
        return thread;
    }

    public static void Main()
    {
        int nt = Threads();
        for (int i = 0; i < 256; i++) Comp[i] = (byte)i;
        string from = "ACBDGHKMNSRUTWVYacbdghkmnsrutwvy", to = "TGVHCDMKNSYAAWBRTGVHCDMKNSYAAWBR";
        for (int i = 0; i < from.Length; i++) Comp[from[i]] = (byte)to[i];
        var memory = new MemoryStream();
        using (var stdin = Console.OpenStandardInput()) stdin.CopyTo(memory);
        byte[] input = memory.GetBuffer();
        int size = (int)memory.Length;
        // The current header line is input[header..start), its sequence compacted in
        // input[start..end); header < 0 before the first one. writer: the thread filling and writing
        // the sequence before, which only reads below the current header line.
        int header = -1, start = -1, end = -1;
        Thread writer = null;
        for (int pos = 0; pos < size;)
        {
            int eol = Array.IndexOf(input, (byte)'\n', pos, size - pos);
            if (eol < 0) eol = size;
            int next = Math.Min(eol + 1, size);
            if (input[pos] == '>')
            {
                if (header >= 0)
                {
                    writer?.Join();
                    if (nt > 1) writer = StartFlush(input, header, start, end - start, nt - 1);
                    else Flush(input, header, start, end - start, 1);
                }
                header = pos;
                start = end = next;
            }
            else if (header >= 0)
            {
                Array.Copy(input, pos, input, end, eol - pos);
                end += eol - pos;
            }
            pos = next;
        }
        writer?.Join();
        if (header >= 0) Flush(input, header, start, end - start, nt);
    }
}
