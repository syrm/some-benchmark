// jsonparse, optimized table (see algos/OPT.md): the single-thread algorithm (single/README.md),
// with the ten parses and walks (independent rounds) run by BENCH_CPU goroutines taking rounds from
// an atomic counter; the totals of the last round are printed; Go version: encoding/json into
// interface{} trees (numbers kept as json.Number). Builds the document of n records
// (single/README.md), writes it once, then parses the text 10 times into a tree and walks each
// tree; prints the size of the text and the totals of the last walk.
package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"os"
	"runtime"
	"strconv"
	"strings"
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

type walk struct {
	objects, arrays, strs, stringBytes, trues uint64
	integers, quarters                        int64
}

func (w *walk) visit(v any) {
	switch x := v.(type) {
	case map[string]any:
		w.objects++
		for k, e := range x {
			w.stringBytes += uint64(len(k))
			w.visit(e)
		}
	case []any:
		w.arrays++
		for _, e := range x {
			w.visit(e)
		}
	case string:
		w.strs++
		w.stringBytes += uint64(len(x))
	case json.Number:
		if !strings.ContainsAny(string(x), ".eE") {
			i, _ := x.Int64()
			w.integers += i
		} else {
			f, _ := x.Float64()
			w.quarters += int64(f * 4.0)
		}
	case bool:
		if x {
			w.trues++
		}
	}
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
	text, err := json.Marshal(build(n))
	if err != nil {
		panic(err)
	}
	var last walk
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
				d := json.NewDecoder(bytes.NewReader(text))
				d.UseNumber()
				var tree any
				if err := d.Decode(&tree); err != nil {
					panic(err)
				}
				var w walk
				w.visit(tree)
				if round == 9 {
					last = w
				}
			}
		}()
	}
	wg.Wait()
	fmt.Printf("bytes=%d objects=%d arrays=%d strings=%d stringBytes=%d trues=%d integers=%d quarters=%d\n",
		len(text), last.objects, last.arrays, last.strs, last.stringBytes, last.trues, last.integers, last.quarters)
}
