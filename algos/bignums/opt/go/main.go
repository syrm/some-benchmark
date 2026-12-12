// bignums, optimized table (see algos/OPT.md): the single-thread algorithm, with the 4r
// computations (four per round, every round independent) run by BENCH_CPU goroutines taking them
// from an atomic counter; the lines of the last round are printed. As in the single-thread table:
// 6000!, fib(100000), sqrt(2) and e to 1000 decimals on multiprecision integers (Newton and a
// fixed-point series), each converted to decimal text, the whole repeated r times, with the
// multiprecision integers of the standard library (math/big).
package main

import (
	"fmt"
	"math/big"
	"os"
	"runtime"
	"strconv"
	"sync"
	"sync/atomic"
)

func decimals(name, t string) string {
	return fmt.Sprintf("%s: %s.%s ... %s", name, t[:1], t[1:11], t[len(t)-20:])
}

func power10(e int64) *big.Int {
	return new(big.Int).Exp(big.NewInt(10), big.NewInt(e), nil)
}

func factorial() string {
	f := big.NewInt(1)
	for k := int64(2); k <= 6000; k++ {
		f.Mul(f, big.NewInt(k))
	}
	t := f.String()
	sum := 0
	for i := 0; i < len(t); i++ {
		sum += int(t[i] - '0')
	}
	return fmt.Sprintf("6000!: %d digits, sum %d", len(t), sum)
}

func fibonacci() string {
	a, b := big.NewInt(0), big.NewInt(1)
	for k := 0; k < 100000; k++ {
		c := new(big.Int).Add(a, b)
		a, b = b, c
	}
	t := a.String()
	return fmt.Sprintf("fib(100000): %d digits, last %s", len(t), t[len(t)-20:])
}

func sqrt2() string {
	s := new(big.Int).Mul(power10(2000), big.NewInt(2))
	x := new(big.Int).Mul(power10(999), big.NewInt(14))
	q := new(big.Int)
	two := big.NewInt(2)
	for k := 0; k < 12; k++ {
		q.Quo(s, x)
		x.Add(x, q)
		x.Quo(x, two)
	}
	return decimals("sqrt(2)", x.String())
}

func euler() string {
	term := power10(1010)
	e := new(big.Int).Set(term)
	for k := int64(1); k < 460; k++ {
		term.Quo(term, big.NewInt(k))
		e.Add(e, term)
	}
	e.Quo(e, power10(10))
	return decimals("e", e.String())
}

func threads() int {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return t
	}
	return runtime.NumCPU()
}

func main() {
	r := 1
	if len(os.Args) > 1 {
		r, _ = strconv.Atoi(os.Args[1])
	}
	jobs := []func() string{factorial, fibonacci, sqrt2, euler}
	lines := make([]string, 4)
	var next atomic.Int64
	var wg sync.WaitGroup
	for t := 0; t < threads(); t++ {
		wg.Add(1)
		go func() {
			defer wg.Done()
			for {
				j := int(next.Add(1) - 1)
				if j >= 4*r {
					return
				}
				line := jobs[j%4]()
				if j/4 == r-1 {
					lines[j%4] = line
				}
			}
		}()
	}
	wg.Wait()
	for _, l := range lines {
		fmt.Println(l)
	}
}
