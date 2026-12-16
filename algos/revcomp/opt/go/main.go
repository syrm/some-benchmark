// revcomp, opt table (SPEC.md §5.4, annex A.12): the single program's algorithm and structure (the
// whole input read into one buffer by io.ReadAll, each sequence compacted in place after its header
// line, one COMP lookup per nucleotide read from the end, each sequence written in one write), with
// goroutines in a free split (family 1) and processing overlapped with the splitting into lines,
// which opt allows: once a sequence is complete, a goroutine fills and writes it, with its header,
// while the main goroutine compacts the next one; that goroutine is awaited before the next one
// starts, so the output keeps the input's order. The output lines of a sequence are split into
// contiguous runs, one per goroutine, the calling one taking the last. At most T = BENCH_CPU (else
// the number of logical processors) goroutines compute: T-1 fill a sequence while the main one
// compacts the next, T fill the last one; with one, everything runs in turn on the main goroutine.
// No other family applies: no structure to lay out, no call to keep from inlining, and nothing for
// sync.Pool to recycle (each sequence's output buffer is larger than the one before).
package main

import (
	"bytes"
	"io"
	"os"
	"runtime"
	"strconv"
	"sync"
)

const LINE = 60

var comp [256]byte

// fill writes the output lines first..last-1 of the reverse complement of seq.
func fill(seq, out []byte, first, last int) {
	n := len(seq)
	for l := first; l < last; l++ {
		end := min(LINE*(l+1), n)
		for i := LINE * l; i < end; i++ {
			out[i+l] = comp[seq[n-1-i]]
		}
		out[end+l] = '\n'
	}
}

// threads is T: BENCH_CPU when it holds a positive integer, else the number of logical processors.
func threads() int {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return t
	}
	return runtime.NumCPU()
}

func write(b []byte) {
	if _, err := os.Stdout.Write(b); err != nil {
		panic(err)
	}
}

// flush writes header, then the reverse complement of seq filled by nt goroutines, the calling one
// included.
func flush(header, seq []byte, nt int) {
	lines := (len(seq) + LINE - 1) / LINE
	out := make([]byte, len(seq)+lines)
	var wg sync.WaitGroup
	for t := range nt - 1 {
		first, last := lines*t/nt, lines*(t+1)/nt
		wg.Go(func() { fill(seq, out, first, last) })
	}
	fill(seq, out, lines*(nt-1)/nt, lines)
	wg.Wait()
	write(header)
	write(out)
}

func main() {
	nt := threads()
	for i := range comp {
		comp[i] = byte(i)
	}
	from, to := "ACBDGHKMNSRUTWVYacbdghkmnsrutwvy", "TGVHCDMKNSYAAWBRTGVHCDMKNSYAAWBR"
	for i := range len(from) {
		comp[from[i]] = to[i]
	}
	input, err := io.ReadAll(os.Stdin)
	if err != nil {
		panic(err)
	}
	// The current header line is input[header:start], its sequence compacted in input[start:end];
	// header < 0 before the first one. writer: the goroutine filling and writing the sequence before,
	// which only reads below the current header line.
	header, start, end := -1, -1, -1
	var writer sync.WaitGroup
	for pos := 0; pos < len(input); {
		eol := len(input)
		if i := bytes.IndexByte(input[pos:], '\n'); i >= 0 {
			eol = pos + i
		}
		next := min(eol+1, len(input))
		if input[pos] == '>' {
			if header >= 0 {
				h, s := input[header:start], input[start:end]
				writer.Wait()
				if nt > 1 {
					writer.Go(func() { flush(h, s, nt-1) })
				} else {
					flush(h, s, 1)
				}
			}
			header, start, end = pos, next, next
		} else if header >= 0 {
			end += copy(input[end:], input[pos:eol])
		}
		pos = next
	}
	writer.Wait()
	if header >= 0 {
		flush(input[header:start], input[start:end], nt)
	}
}
