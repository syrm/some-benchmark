// fannkuch-redux, opt table (SPEC.md §5.4, annex A.3): the single's algorithm and arrays (each
// permutation copied into perm and flipped element by element, [16]int32 values), with family 1
// only, a dynamic split: the n! permutations, numbered in the single's counting order, are cut into
// 256 blocks of contiguous indices per goroutine, which T = BENCH_CPU goroutines (sync.WaitGroup)
// take one after the other from an atomic counter (sync/atomic), so that a goroutine done early
// takes the blocks left. Each block rebuilds the generator state at its first index (factorial
// number system), as the multi does; the sign of a permutation's flips in the checksum follows its
// global index, and the integer sums make the output independent of the split. The other families
// have nothing to give here: the arrays are already values of a primitive type on the stack,
// nothing is allocated per permutation (sync.Pool), and Go can only forbid inlining and has no
// aliasing annotation.
package main

import (
	"fmt"
	"os"
	"runtime"
	"strconv"
	"sync"
	"sync/atomic"
)

// block is bloc(first, last) of the annex (multi table): the checksum and maximum flips of the
// permutations of indices first .. last-1.
func block(n int, first, last int64) (int64, int32) {
	var checksum int64
	var maxFlips int32
	if first >= last {
		return checksum, maxFlips
	}
	var perm, perm1, count [16]int32
	for i := range n {
		perm1[i] = int32(i)
	}
	idx := first
	f := int64(1) // (n-1)!
	for i := 2; i < n; i++ {
		f *= int64(i)
	}
	for i := n - 1; i >= 1; i-- {
		d := idx / f
		idx %= f
		count[i] = int32(i + 1 - int(d))
		for range d {
			p0 := perm1[0]
			for j := range i {
				perm1[j] = perm1[j+1]
			}
			perm1[i] = p0
		}
		f /= int64(i)
	}
	r := 1
	for p := first; ; p++ {
		copy(perm[:n], perm1[:n])
		var flips int32
		for k := perm[0]; k != 0; k = perm[0] {
			for i := range (k + 1) / 2 {
				perm[i], perm[k-i] = perm[k-i], perm[i]
			}
			flips++
		}
		maxFlips = max(maxFlips, flips)
		if p%2 == 0 {
			checksum += int64(flips)
		} else {
			checksum -= int64(flips)
		}
		if p+1 == last {
			return checksum, maxFlips
		}
		for {
			p0 := perm1[0]
			for i := range r {
				perm1[i] = perm1[i+1]
			}
			perm1[r] = p0
			count[r]--
			if count[r] > 0 {
				break
			}
			r++
		}
		for r != 1 {
			count[r-1] = int32(r)
			r--
		}
	}
}

// threads is T: BENCH_CPU when it holds a positive integer, else the number of logical processors.
func threads() int64 {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return int64(t)
	}
	return int64(runtime.NumCPU())
}

func main() {
	n := 11
	if len(os.Args) > 1 {
		var err error
		if n, err = strconv.Atoi(os.Args[1]); err != nil {
			panic(err)
		}
	}
	nt := threads()
	total := int64(1) // n!
	for i := 2; i <= n; i++ {
		total *= int64(i)
	}
	// 256 blocks per goroutine: the goroutines end within one block (1/256 of a share) of each
	// other, and rebuilding the state at a block start costs only a few hundred moves.
	blocks := nt * 256
	var next atomic.Int64
	checksums := make([]int64, nt)
	maxFlips := make([]int32, nt)
	var wg sync.WaitGroup
	for t := range nt {
		wg.Go(func() {
			var c int64
			var m int32
			for {
				b := next.Add(1) - 1
				if b >= blocks {
					break
				}
				bc, bm := block(n, total*b/blocks, total*(b+1)/blocks)
				c += bc
				m = max(m, bm)
			}
			checksums[t], maxFlips[t] = c, m
		})
	}
	wg.Wait()
	var checksum int64
	var flips int32
	for t := range nt {
		checksum += checksums[t]
		flips = max(flips, maxFlips[t])
	}
	fmt.Printf("%d\nPfannkuchen(%d) = %d\n", checksum, n, flips)
}
