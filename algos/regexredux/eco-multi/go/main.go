// regexredux, écosystème, eco-multi (SPEC.md, annex A.11), with Go's regexp package (default
// options), each pattern compiled where it is used: the eco-single algorithm, whose ten tasks
// (task 0: the five IUB replacements one after the other; tasks 1 to 9: the nine variant counts)
// are split into T = BENCH_CPU (default: the logical processors) static contiguous blocks, tasks
// 10*t/T to 10*(t+1)/T - 1 on goroutine t (started once, then awaited with a sync.WaitGroup).
// Reading and cleaning the input (">.*\n|\n" replaced by nothing), and the output, stay on the
// main goroutine.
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
)

var variants = [9]string{
	"agggtaaa|tttaccct", "[cgt]gggtaaa|tttaccc[acg]", "a[act]ggtaaa|tttacc[agt]t",
	"ag[act]gtaaa|tttac[agt]ct", "agg[act]taaa|ttta[agt]cct", "aggg[acg]aaa|ttt[cgt]ccct",
	"agggt[cgt]aa|tt[acg]accct", "agggta[cgt]a|t[acg]taccct", "agggtaa[cgt]|[acg]ttaccct",
}

var iub = [5][2]string{
	{"tHa[Nt]", "<4>"}, {"aND|caN|Ha[DS]|WaS", "<3>"}, {"a[NSt]|BY", "<2>"},
	{"<[^>]*>", "|"}, {`\|[^|][^|]*\|`, "-"},
}

func count(pattern string, seq []byte) int {
	return len(regexp.MustCompile(pattern).FindAllIndex(seq, -1))
}

func replace(pattern, replacement string, seq []byte) []byte {
	return regexp.MustCompile(pattern).ReplaceAllLiteral(seq, []byte(replacement))
}

// task 0: the length after the five IUB replacements; task i (1 to 9): the matches of variant i - 1.
func task(i int, seq []byte) int {
	if i > 0 {
		return count(variants[i-1], seq)
	}
	s := seq
	for _, r := range iub {
		s = replace(r[0], r[1], s)
	}
	return len(s)
}

// threads is BENCH_CPU when it holds a positive integer, else the logical processors.
func threads() int {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return t
	}
	return runtime.NumCPU()
}

func main() {
	input, err := io.ReadAll(os.Stdin)
	if err != nil {
		panic(err)
	}
	seq := replace(">.*\n|\n", "", input)
	var results [10]int
	nt := threads()
	var wg sync.WaitGroup
	for t := range nt {
		wg.Go(func() {
			for i := 10 * t / nt; i < 10*(t+1)/nt; i++ {
				results[i] = task(i, seq)
			}
		})
	}
	wg.Wait()
	out := bufio.NewWriter(os.Stdout)
	for i, v := range variants {
		fmt.Fprintf(out, "%s %d\n", v, results[i+1])
	}
	fmt.Fprintf(out, "\n%d\n%d\n%d\n", len(input), len(seq), results[0])
	out.Flush()
}
