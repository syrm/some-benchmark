// spectral-norm, opt table (SPEC.md §5.4, annex A.13): the single's algorithm (A(i, j) divided for
// each element, one scalar sum per row in the order j = 0 … n-1) and its vectors u, v, tmp, with
// family 1 only: each of the 40 matrix-vector products is shared by T = BENCH_CPU goroutines, started
// then waited (sync.WaitGroup) as in the multi, but each takes the next chunk of 4 rows from an
// atomic counter instead of a fixed block, so a goroutine that the runtime starts late does fewer
// rows. The goroutines already run on the OS threads the runtime keeps from one product to the next:
// the threads created once of the Rust opt are the Go multi's default. The dot products and the
// output are computed on the main goroutine as in the single, so the result does not depend on T.
// Every product added to a sum is converted with float64(), which forbids Go to fuse them into a
// multiply-add (SPEC.md §4.7).
package main

import (
	"fmt"
	"math"
	"os"
	"runtime"
	"strconv"
	"sync"
	"sync/atomic"
)

const chunk = 4 // rows taken at a time: a few tens of microseconds of work at the bench size

func a(i, j int) float64 {
	return 1.0 / float64((i+j)*(i+j+1)/2+i+1)
}

// threads is T: BENCH_CPU when it holds a positive integer, else the number of logical processors.
func threads() int {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return t
	}
	return runtime.NumCPU()
}

// rows computes out[i] for the rows i in [from, to) of A·v, or of Aᵗ·v if transposed.
func rows(v, out []float64, from, to int, transposed bool) {
	for i := from; i < to; i++ {
		s := 0.0
		if transposed {
			for j, x := range v {
				s += float64(a(j, i) * x)
			}
		} else {
			for j, x := range v {
				s += float64(a(i, j) * x)
			}
		}
		out[i] = s
	}
}

func product(nt int, v, out []float64, transposed bool) {
	n := len(v)
	var next atomic.Int64
	var wg sync.WaitGroup
	for range nt {
		wg.Go(func() {
			for {
				from := int(next.Add(chunk) - chunk)
				if from >= n {
					return
				}
				rows(v, out, from, min(from+chunk, n), transposed)
			}
		})
	}
	wg.Wait()
}

func main() {
	n := 5500
	if len(os.Args) > 1 {
		var err error
		if n, err = strconv.Atoi(os.Args[1]); err != nil {
			panic(err)
		}
	}
	nt := threads()
	u := make([]float64, n)
	v := make([]float64, n)
	tmp := make([]float64, n)
	for i := range u {
		u[i] = 1.0
	}
	for range 10 {
		product(nt, u, tmp, false)
		product(nt, tmp, v, true)
		product(nt, v, tmp, false)
		product(nt, tmp, u, true)
	}
	vbv, vv := 0.0, 0.0
	for i := range u {
		vbv += float64(u[i] * v[i])
		vv += float64(v[i] * v[i])
	}
	fmt.Printf("%.9f\n", math.Sqrt(vbv/vv))
}
