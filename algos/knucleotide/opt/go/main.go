// k-nucleotide, optimized table (see algos/OPT.md): the single-thread algorithm, with the seven
// tables (k = 1, 2, 3, 4, 6, 12, 18) built at the same time, one goroutine each (the Go runtime
// runs them on BENCH_CPU threads, GOMAXPROCS), each writing its lines into a bytes.Buffer, printed
// in order at the end. Every k-mer coded on 2 bits per nucleotide in a 64-bit key and counted in a
// map[uint64]uint32.
package main

import (
	"bufio"
	"bytes"
	"fmt"
	"io"
	"os"
	"sort"
	"sync"
)

func code(c byte) uint64 {
	switch c {
	case 'A':
		return 0
	case 'C':
		return 1
	case 'G':
		return 2
	}
	return 3
}

func count(seq []byte, k, first, last int, table map[uint64]uint32) {
	for i := first; i < last; i++ {
		key := uint64(0)
		for j := 0; j < k; j++ {
			key = key*4 + code(seq[i+j])
		}
		table[key]++
	}
}

func tableOf(seq []byte, k int) map[uint64]uint32 {
	table := make(map[uint64]uint32)
	if len(seq) >= k {
		count(seq, k, 0, len(seq)-k+1, table)
	}
	return table
}

func frequencies(out *bufio.Writer, seq []byte, k int) {
	type entry struct {
		key   uint64
		count uint32
	}
	var entries []entry
	for key, n := range tableOf(seq, k) {
		entries = append(entries, entry{key, n})
	}
	sort.Slice(entries, func(a, b int) bool {
		if entries[a].count != entries[b].count {
			return entries[a].count > entries[b].count
		}
		return entries[a].key < entries[b].key
	})
	total := float64(len(seq) - k + 1)
	for _, e := range entries {
		text := make([]byte, k)
		for j := 0; j < k; j++ {
			text[j] = "ACGT"[(e.key>>(2*(k-1-j)))&3]
		}
		fmt.Fprintf(out, "%s %.3f\n", text, 100*float64(e.count)/total)
	}
	fmt.Fprintln(out)
}

func occurrences(out *bufio.Writer, seq []byte, motif string) {
	table := tableOf(seq, len(motif))
	key := uint64(0)
	for j := 0; j < len(motif); j++ {
		key = key*4 + code(motif[j])
	}
	fmt.Fprintf(out, "%d\t%s\n", table[key], motif)
}

func main() {
	input, _ := io.ReadAll(os.Stdin)
	seq := make([]byte, 0, len(input))
	inside := false
	for _, line := range bytes.Split(input, []byte{'\n'}) {
		if len(line) > 0 && line[0] == '>' {
			if inside {
				break
			}
			inside = bytes.HasPrefix(line, []byte(">THREE"))
		} else if inside {
			seq = append(seq, bytes.ToUpper(line)...)
		}
	}
	// Job j: frequencies(1), frequencies(2), then the five motifs; started longest k first.
	motifs := []string{"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"}
	var texts [7]bytes.Buffer
	var wg sync.WaitGroup
	for j := 6; j >= 0; j-- {
		wg.Add(1)
		go func() {
			defer wg.Done()
			out := bufio.NewWriter(&texts[j])
			if j < 2 {
				frequencies(out, seq, j+1)
			} else {
				occurrences(out, seq, motifs[j-2])
			}
			out.Flush()
		}()
	}
	wg.Wait()
	for j := range texts {
		os.Stdout.Write(texts[j].Bytes())
	}
}
