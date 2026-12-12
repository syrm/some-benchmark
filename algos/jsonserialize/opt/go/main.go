// jsonserialize, optimized table (see algos/OPT.md): the single-thread algorithm
// (single/README.md), with the ten builds and writes (independent rounds) run by BENCH_CPU
// goroutines taking rounds from an atomic counter; the text of the last round is checked; Go
// version: encoding/json from interface{} trees. 10 times, builds the document of n records
// (single/README.md) and writes it in compact form; prints the size and the CRC-32 (IEEE) of the
// last text.
package main

import (
	"encoding/json"
	"fmt"
	"hash/crc32"
	"os"
	"runtime"
	"strconv"
	"sync"
	"sync/atomic"
)

type gen struct{ state uint64 }

func (g *gen) next() uint64 {
	g.state = g.state*6364136223846793005 + 1442695040888963407
	return g.state >> 33
}

// Maps are written with sorted keys, which is the insertion order of the other versions.
func (g *gen) record(i uint64) map[string]any {
	r := make(map[string]any, 8)
	r["active"] = g.next()%2 == 0
	r["big"] = int64(g.next()%1000000007) * 1000
	r["id"] = int64(i)
	r["name"] = "user-" + strconv.FormatUint(g.next()%1000000, 10)
	r["nested"] = map[string]any{"depth": map[string]any{"value": int64(i % 1000)}}
	if i%16 == 0 {
		r["note"] = "line\n\"quoted\"\\end"
	} else {
		r["note"] = "note " + strconv.FormatUint(i, 10)
	}
	scores := make([]any, 4)
	for k := range scores {
		scores[k] = float64(2*(g.next()%200000)+1) / 4.0
	}
	r["scores"] = scores
	count := g.next() % 4
	tags := make([]any, count)
	for k := range tags {
		tags[k] = "t" + strconv.FormatUint(g.next()%50, 10)
	}
	r["tags"] = tags
	return r
}

func build(n uint64) map[string]any {
	g := &gen{state: 42}
	records := make([]any, n)
	for i := uint64(0); i < n; i++ {
		records[i] = g.record(i)
	}
	return map[string]any{"count": int64(n), "records": records}
}

func threads() int {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return t
	}
	return runtime.NumCPU()
}

func main() {
	n := uint64(1000)
	if len(os.Args) > 1 {
		n, _ = strconv.ParseUint(os.Args[1], 10, 64)
	}
	var text []byte
	var next atomic.Int64
	var wg sync.WaitGroup
	for t := 0; t < threads(); t++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for {
				round := next.Add(1) - 1
				if round >= 10 {
					return
				}
				out, err := json.Marshal(build(n))
				if err != nil {
					panic(err)
				}
				if round == 9 {
					text = out
				}
			}
		}()
	}
	wg.Wait()
	fmt.Printf("bytes=%d crc32=%d\n", len(text), crc32.ChecksumIEEE(text))
}
