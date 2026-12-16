// binarytrees, opt table (SPEC.md §5.4): the single's algorithm and trees (one allocation of the Go
// runtime per node, &Node{}, the node before its children, each tree dropped as soon as it is
// checked), with family 1 only: T goroutines take tasks one by one from an atomic counter. The
// tasks are the stretch tree, the long-lived tree (made and checked, then kept until the end of
// main), then blocks of about it / 8T trees of every depth, deepest first. Unlike the multi, no
// depth waits for the slowest goroutine of the one before, and the two big trees do not run alone
// on the main goroutine. T = BENCH_CPU, else the number of logical processors. No arena: Go's
// standard library has none (§5.4, family 7), and sync.Pool for the nodes made the program 64 %
// slower (JOURNAL.md).
package main

import (
	"fmt"
	"os"
	"runtime"
	"strconv"
	"sync"
	"sync/atomic"
)

type Node struct {
	left, right *Node
}

func makeTree(d int) *Node {
	n := &Node{}
	if d > 0 {
		n.left = makeTree(d - 1)
		n.right = makeTree(d - 1)
	}
	return n
}

func check(n *Node) int64 {
	if n.left == nil {
		return 1
	}
	return 1 + check(n.left) + check(n.right)
}

func threads() int {
	if t, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && t > 0 {
		return t
	}
	return runtime.NumCPU()
}

func main() {
	n := 21
	if len(os.Args) > 1 {
		var err error
		if n, err = strconv.Atoi(os.Args[1]); err != nil {
			panic(err)
		}
	}
	nt := threads()
	minDepth := 4
	maxDepth := max(minDepth+2, n)
	stretch := maxDepth + 1
	iterations := func(d int) int64 { return int64(1) << (maxDepth - d + minDepth) }

	var stretchCheck, longLivedCheck int64
	var longLived *Node
	checks := make([]atomic.Int64, (maxDepth-minDepth)/2+1) // checks[k]: the trees of depth minDepth + 2k
	tasks := []func(){
		func() { stretchCheck = check(makeTree(stretch)) },
		func() { longLived = makeTree(maxDepth); longLivedCheck = check(longLived) },
	}
	for k := len(checks) - 1; k >= 0; k-- {
		d := minDepth + 2*k
		it := iterations(d)
		block := max(1, it/int64(8*nt))
		for done := int64(0); done < it; done += block {
			count := min(block, it-done)
			tasks = append(tasks, func() {
				var c int64
				for range count {
					c += check(makeTree(d))
				}
				checks[k].Add(c)
			})
		}
	}

	var next atomic.Int64
	var wg sync.WaitGroup
	for range nt {
		wg.Go(func() {
			for i := next.Add(1) - 1; i < int64(len(tasks)); i = next.Add(1) - 1 {
				tasks[i]()
			}
		})
	}
	wg.Wait()

	fmt.Printf("stretch tree of depth %d\t check: %d\n", stretch, stretchCheck)
	for k := range checks {
		d := minDepth + 2*k
		fmt.Printf("%d\t trees of depth %d\t check: %d\n", iterations(d), d, checks[k].Load())
	}
	fmt.Printf("long lived tree of depth %d\t check: %d\n", maxDepth, longLivedCheck)
	runtime.KeepAlive(longLived)
}
