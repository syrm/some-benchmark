// k-nucleotide, opt table (SPEC.md, section 5.4 and annex A.7): the algorithm and the hash table of
// the single table, with family 1 of section 5.4, goroutines with a free split: the positions of
// each of the 7 tables (the frequencies of k = 1 and 2, then the 5 motifs) are cut into BENCH_CPU
// contiguous blocks, each counted into its own table. BENCH_CPU goroutines take the 7 x BENCH_CPU
// blocks one by one from an atomic counter, the largest k first. The goroutine that finishes the
// last block of a table adds the occupied slots of its blocks 1..BENCH_CPU-1, in slot order, into
// block 0 (as the multi table does) and writes its lines into its own buffer, while the others go
// on counting; the buffers are printed in order at the end. No other family helps Go here: it has
// no constant generics to specialize the loop of k (family 2), the table already holds its keys and
// counts in two arrays of integers (families 3 and 6), Go can only forbid inlining (family 4) and
// has no aliasing annotations (family 5); sync.Pool (family 7) would hand back tables that must be
// cleared like new ones.
// The sequence THREE is read from standard input, each letter converted once to a code 0-3; the
// key of every k-mer is recomputed at each position by a loop of k (key*4 + code, 64 bits). The
// hash table is the one the annex imposes, written here: open addressing, uint64 keys and uint32
// counts in two arrays, capacity 1024 at first, multiplicative hash, linear probing, doubled when
// more than half full.
package main

import (
	"bufio"
	"bytes"
	"cmp"
	"fmt"
	"io"
	"os"
	"runtime"
	"slices"
	"strconv"
	"sync"
	"sync/atomic"
)

// table is the hash table of the annex. A slot is empty when its count is 0: every key held has
// been counted at least once.
type table struct {
	keys   []uint64
	counts []uint32
	bits   uint
	size   int
}

func newTable(bits uint) *table {
	return &table{keys: make([]uint64, 1<<bits), counts: make([]uint32, 1<<bits), bits: bits}
}

func (t *table) slot(key uint64) int {
	return int((key * 0x9E3779B97F4A7C15) >> (64 - t.bits))
}

func (t *table) add(key uint64, n uint32) {
	mask := len(t.counts) - 1
	i := t.slot(key)
	for t.counts[i] != 0 {
		if t.keys[i] == key {
			t.counts[i] += n
			return
		}
		i = (i + 1) & mask
	}
	t.keys[i] = key
	t.counts[i] = n
	t.size++
	if t.size*2 > mask+1 {
		// more than half full: double, reinsert every entry in slot order
		old := *t
		*t = *newTable(old.bits + 1)
		for j, c := range old.counts {
			if c != 0 {
				t.add(old.keys[j], c)
			}
		}
	}
}

func (t *table) get(key uint64) uint32 {
	mask := len(t.counts) - 1
	for i := t.slot(key); t.counts[i] != 0; i = (i + 1) & mask {
		if t.keys[i] == key {
			return t.counts[i]
		}
	}
	return 0
}

func code(c byte) byte {
	switch c {
	case 'A', 'a':
		return 0
	case 'C', 'c':
		return 1
	case 'G', 'g':
		return 2
	case 'T', 't':
		return 3
	}
	panic(fmt.Sprintf("not a nucleotide: %q", c))
}

func count(seq []byte, k, first, last int, t *table) {
	for i := first; i < last; i++ {
		key := uint64(0)
		for _, c := range seq[i : i+k] {
			key = key*4 + uint64(c)
		}
		t.add(key, 1)
	}
}

func frequencies(out *bytes.Buffer, t *table, length, k int) {
	type entry struct {
		key   uint64
		count uint32
	}
	entries := make([]entry, 0, t.size)
	for j, n := range t.counts {
		if n != 0 {
			entries = append(entries, entry{t.keys[j], n})
		}
	}
	slices.SortFunc(entries, func(a, b entry) int {
		return cmp.Or(cmp.Compare(b.count, a.count), cmp.Compare(a.key, b.key))
	})
	total := float64(max(length-k+1, 0))
	text := make([]byte, k)
	for _, e := range entries {
		for j := range k {
			text[j] = "ACGT"[(e.key>>(2*(k-1-j)))&3]
		}
		fmt.Fprintf(out, "%s %.3f\n", text, 100*float64(e.count)/total)
	}
	fmt.Fprintln(out)
}

func occurrences(out *bytes.Buffer, t *table, motif string) {
	key := uint64(0)
	for j := range len(motif) {
		key = key*4 + uint64(code(motif[j]))
	}
	fmt.Fprintf(out, "%d\t%s\t%d\n", t.get(key), motif, t.size)
}

func threads() int {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return t
	}
	return runtime.NumCPU()
}

// The 7 tables in output order, with their length k.
var (
	motifs = [5]string{"GGT", "GGTA", "GGTATT", "GGTATTTTAATT", "GGTATTTTAATTTATAGT"}
	taskK  = [7]int{1, 2, 3, 4, 6, 12, 18}
)

// run returns the lines of the 7 tables, in output order.
func run(seq []byte, nt int) []bytes.Buffer {
	// Block b of table task is blocks[task*nt+b], until the last block of the table merges them.
	blocks := make([]*table, 7*nt)
	var left [7]atomic.Int64
	for task := range left {
		left[task].Store(int64(nt))
	}
	texts := make([]bytes.Buffer, 7)
	var next atomic.Int64
	var wg sync.WaitGroup
	for range nt {
		wg.Go(func() {
			for {
				n := int(next.Add(1) - 1)
				if n >= 7*nt {
					return
				}
				task, b := 6-n/nt, n%nt
				k := taskK[task]
				positions := max(len(seq)-k+1, 0)
				t := newTable(10)
				count(seq, k, positions*b/nt, positions*(b+1)/nt, t)
				blocks[task*nt+b] = t
				// The goroutine whose decrement reaches 0 sees the tables stored by the others.
				if left[task].Add(-1) > 0 {
					continue
				}
				t = blocks[task*nt]
				for _, other := range blocks[task*nt+1 : (task+1)*nt] {
					for j, c := range other.counts {
						if c != 0 {
							t.add(other.keys[j], c)
						}
					}
				}
				if task < 2 {
					frequencies(&texts[task], t, len(seq), k)
				} else {
					occurrences(&texts[task], t, motifs[task-2])
				}
			}
		})
	}
	wg.Wait()
	return texts
}

// readSequence returns the lines after the one that starts with ">THREE", up to the next '>'
// line, as codes 0-3.
func readSequence() []byte {
	input, err := io.ReadAll(os.Stdin)
	if err != nil {
		panic(err)
	}
	seq := make([]byte, 0, len(input))
	inside := false
	for line := range bytes.SplitSeq(input, []byte{'\n'}) {
		if len(line) > 0 && line[0] == '>' {
			if inside {
				break
			}
			inside = bytes.HasPrefix(line, []byte(">THREE"))
		} else if inside {
			for _, c := range line {
				seq = append(seq, code(c))
			}
		}
	}
	return seq
}

func main() {
	nt := threads()
	seq := readSequence()
	out := bufio.NewWriter(os.Stdout)
	texts := run(seq, nt)
	for i := range texts {
		out.Write(texts[i].Bytes())
	}
	if err := out.Flush(); err != nil {
		panic(err)
	}
}
