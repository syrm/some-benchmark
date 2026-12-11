// Benchmarks Game fasta, multithreaded without any sequential section: a port to Go of the Rust
// program reference-rust/fasta-rust-jump (itself a port of the Tenor program src-threads-jump),
// same algorithm (not a Benchmarks Game program).
//
// The random sequences are cut into blocks of 16384 lines and each block computes the generator
// state at its start by an exact jump-ahead (the generator is an affine map modulo IM, so n steps
// are one affine map, composed by squaring). Inside a block: 12-lane LCG with the 12-step jump and
// a selection table (one load per nucleotide). Worker goroutines (BENCH_CPU, else the available
// processors) take the blocks in turn; only the output is ordered: a block is written after the
// previous one, and its writer wakes only the worker of the next block (one channel per worker).
package main

import (
	"os"
	"runtime"
	"strconv"
	"sync"
)

const (
	IM = 139968
	IA = 3877
	IC = 29573
	// Exact 12-step jump-ahead constants: s_{k+12} = (s_k * A12 + C12) % IM (< 2^32 before the %).
	A12 = 2449
	C12 = 133476
	// Modular inverse of IA mod IM: 3877 * 80941 = 1 (mod 139968).
	INV_IA       = 80941
	LINE         = 60
	BLOCK_LINES  = 16384
	BLOCK        = BLOCK_LINES * LINE
	REPEAT_TILES = 16
)

const ALU = "GGCCGGGCGCGGTGGCTCACGCCTGTAATCCCAGCACTTTGG" +
	"GAGGCCGAGGCGGGCGGATCACCTGAGGTCAGGAGTTCGAGA" +
	"CCAGCCTGGCCAACATGGTGAAACCCCGTCTCTACTAAAAAT" +
	"ACAAAAATTAGCCGGGCGTGGTGGCGCGCGCCTGTAATCCCA" +
	"GCTACTCGGGAGGCTGAGGCAGGAGAATCGCTTGAACCCGGG" +
	"AGGCGGAGGTTGCAGTGAGCCGAGATCGCGCCACTGCACTCC" +
	"AGCCTGGGCGACAGAGCGAGACTCCGTCTCAAAAA"

var out = os.Stdout

func write(b []byte) {
	if _, err := out.Write(b); err != nil {
		os.Exit(1)
	}
}

// Previous LCG state: inverse of s -> (s * IA + IC) % IM.
func prevSeed(s uint32) uint32 {
	return uint32((uint64(s) + (IM - IC)) * INV_IA % IM)
}

// The generator state n steps after s: the affine map s -> (IA * s + IC) % IM applied n times.
func jump(s uint32, n uint64) uint32 {
	a, c, ba, bc := uint64(1), uint64(0), uint64(IA), uint64(IC)
	for ; n > 0; n >>= 1 {
		if n&1 == 1 {
			a = ba * a % IM
			c = (ba*c + bc) % IM
		}
		bc = (ba*bc + bc) % IM
		ba = ba * ba % IM
	}
	return uint32((a*uint64(s) + c) % IM)
}

// Nucleotide selected for each generator output r: the first symbol whose cumulative probability
// exceeds r / IM (the last symbol if none does).
func selectionTable(symbols string, probabilities []float64) []byte {
	table := make([]byte, IM)
	sum, j := probabilities[0], 0
	for i := range table {
		r := float64(i) / IM
		for j+1 < len(symbols) && r >= sum {
			j++
			sum += probabilities[j]
		}
		table[i] = symbols[j]
	}
	return table
}

// The ALU sequence repeated over count nucleotides, in lines of 60.
func repeat(header string, count int) {
	write([]byte(header))
	n := len(ALU)
	periodBytes := n * (LINE + 1)
	tiled := make([]byte, 0, periodBytes*REPEAT_TILES)
	for line := 0; line < n; line++ {
		for c := 0; c < LINE; c++ {
			tiled = append(tiled, ALU[(line*LINE+c)%n])
		}
		tiled = append(tiled, '\n')
	}
	for t := 1; t < REPEAT_TILES; t++ {
		tiled = append(tiled, tiled[:periodBytes]...)
	}
	periods := count / (n * LINE)
	for i := 0; i < periods/REPEAT_TILES; i++ {
		write(tiled)
	}
	write(tiled[:periods%REPEAT_TILES*periodBytes])
	rest := count - periods*n*LINE
	write(tiled[:rest+rest/LINE])
	if rest%LINE != 0 {
		write([]byte{'\n'})
	}
}

// Fills lines of 60 nucleotides (each followed by its newline, already in place) that follow state
// s: 12 independent lanes, each advanced by the 12-step jump.
func fillLines(buffer []byte, lines int, s uint32, table []byte) {
	table = table[:IM]
	var lanes [12]uint32
	lanes[11] = s
	for j := 10; j >= 0; j-- {
		lanes[j] = prevSeed(lanes[j+1])
	}
	for l := 0; l < lines; l++ {
		line := buffer[l*(LINE+1) : l*(LINE+1)+LINE]
		for g := 0; g < LINE; g += 12 {
			group := line[g : g+12]
			for k := range lanes {
				lanes[k] = (lanes[k]*A12 + C12) % IM
				group[k] = table[lanes[k]]
			}
		}
	}
}

// Writes count nucleotides drawn from table, after generator state seed, with threads workers.
func random(header string, seed uint32, count int, table []byte, threads int) {
	write([]byte(header))
	blocks := (count + BLOCK - 1) / BLOCK
	n := min(threads, blocks)
	if n == 0 {
		return
	}
	turns := make([]chan struct{}, n)
	for i := range turns {
		turns[i] = make(chan struct{}, 1)
	}
	turns[0] <- struct{}{}
	var wg sync.WaitGroup
	for first := 0; first < n; first++ {
		wg.Add(1)
		go func(first int) {
			defer wg.Done()
			buffer := make([]byte, BLOCK_LINES*(LINE+1))
			for l := 0; l < BLOCK_LINES; l++ {
				buffer[l*(LINE+1)+LINE] = '\n'
			}
			for b := first; b < blocks; b += n {
				start := b * BLOCK
				length := min(count-start, BLOCK)
				s := jump(seed, uint64(start))
				lines := length / LINE
				bytes := lines * (LINE + 1)
				fillLines(buffer, lines, s, table)
				if rem := length - lines*LINE; rem > 0 {
					// Last block only: the final partial line, one step at a time.
					t := jump(s, uint64(lines*LINE))
					for i := 0; i < rem; i++ {
						t = (t*IA + IC) % IM
						buffer[bytes+i] = table[t]
					}
					buffer[bytes+rem] = '\n'
					bytes += rem + 1
				}
				<-turns[first] // the turn of block b
				write(buffer[:bytes])
				turns[(b+1)%n] <- struct{}{}
			}
		}(first)
	}
	wg.Wait()
	<-turns[blocks%n] // the turn after the last block
}

// BENCH_CPU (benchmark harness) when it holds a positive number, else the available processors.
func benchCPU() int {
	if n, err := strconv.Atoi(os.Getenv("BENCH_CPU")); err == nil && n > 0 {
		return n
	}
	return runtime.NumCPU()
}

func main() {
	n := 1000
	if len(os.Args) > 1 {
		n, _ = strconv.Atoi(os.Args[1])
	}
	threads := benchCPU()
	repeat(">ONE Homo sapiens alu\n", n*2)
	iub := selectionTable("acgtBDHKMNRSVWY",
		[]float64{0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02})
	seed := uint32(42)
	random(">TWO IUB ambiguity codes\n", seed, n*3, iub, threads)
	seed = jump(seed, uint64(n*3))
	homo := selectionTable("acgt", []float64{0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008})
	random(">THREE Homo sapiens frequency\n", seed, n*5, homo, threads)
}
