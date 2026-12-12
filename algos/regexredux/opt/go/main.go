// regex-redux, optimized table (see algos/OPT.md): the algorithm of the
// multi-thread table, whose ten tasks (task 0: the five replacements one
// after the other; tasks 1 to 9: the nine variant counts) are taken one by one, task 0 first, by
// BENCH_CPU goroutines from an atomic counter; reading and cleaning stay on the main thread.
// (regexp).
package main

import (
	"bufio"
	"fmt"
	"io"
	"os"
	"regexp"
	"runtime"
	"strconv"
	"sync"
	"sync/atomic"
)

var variants = []string{
	"agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
	"ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
	"agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct",
}

var iub = [][2]string{
	{"tHa[Nt]", "<4>"}, {"aND|caN|Ha[DS]|WaS", "<3>"}, {"a[NSt]|BY", "<2>"},
	{"<[^>]*>", "|"}, {"\\|[^|][^|]*\\|", "-"},
}

func count(pattern string, seq []byte) int {
	return len(regexp.MustCompile(pattern).FindAllIndex(seq, -1))
}

func replace(pattern, replacement string, seq []byte) []byte {
	return regexp.MustCompile(pattern).ReplaceAllLiteral(seq, []byte(replacement))
}

// task 0: the five replacements, one after the other; task i (1 to 9): variant i - 1.
func task(i int, seq []byte) int {
	if i == 0 {
		s := seq
		for _, r := range iub {
			s = replace(r[0], r[1], s)
		}
		return len(s)
	}
	return count(variants[i-1], seq)
}

func threads() int {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return t
	}
	return runtime.NumCPU()
}

func main() {
	input, _ := io.ReadAll(os.Stdin)
	seq := replace(">.*\n|\n", "", input)
	results := make([]int, 10)
	nt := threads()
	var wg sync.WaitGroup
	var next atomic.Int64
	for t := 0; t < nt; t++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for {
				i := int(next.Add(1) - 1)
				if i >= 10 {
					return
				}
				results[i] = task(i, seq)
			}
		}()
	}
	wg.Wait()
	out := bufio.NewWriter(os.Stdout)
	for i, v := range variants {
		fmt.Fprintf(out, "%s %d\n", v, results[i+1])
	}
	fmt.Fprintf(out, "\n%d\n%d\n%d\n", len(input), len(seq), results[0])
	out.Flush()
}
