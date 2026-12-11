// Benchmarks Game fasta, single thread: a port to Go of the Tenor program examples/fasta/src, same
// algorithm (not a Benchmarks Game program): 12-lane LCG with the exact 12-step jump-ahead (5 steps
// of the 12 lanes per line of 60), a selection table (one load per nucleotide) and output buffers
// of 4096 lines. The multithreaded version is fasta-go-jump.go.
package main

import (
	"os"
	"strconv"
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
	BUFFER_LINES = 4096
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

// count nucleotides drawn from table after generator state seed, in lines of 60; returns the state
// after the last one.
func random(header string, seed uint32, count int, table []byte) uint32 {
	write([]byte(header))
	table = table[:IM]
	buffer := make([]byte, BUFFER_LINES*(LINE+1))
	for l := 0; l < BUFFER_LINES; l++ {
		buffer[l*(LINE+1)+LINE] = '\n'
	}
	s := seed
	fullLines := count / LINE
	if fullLines > 0 {
		var lanes [12]uint32
		lanes[11] = s
		for j := 10; j >= 0; j-- {
			lanes[j] = prevSeed(lanes[j+1])
		}
		for done := 0; done < fullLines; {
			batch := min(fullLines-done, BUFFER_LINES)
			for l := 0; l < batch; l++ {
				line := buffer[l*(LINE+1) : l*(LINE+1)+LINE]
				for g := 0; g < LINE; g += 12 {
					group := line[g : g+12]
					for k := range lanes {
						lanes[k] = (lanes[k]*A12 + C12) % IM
						group[k] = table[lanes[k]]
					}
				}
			}
			write(buffer[:batch*(LINE+1)])
			done += batch
		}
		s = lanes[11]
	}
	if rem := count - fullLines*LINE; rem > 0 {
		for i := 0; i < rem; i++ {
			s = (s*IA + IC) % IM
			buffer[i] = table[s]
		}
		buffer[rem] = '\n'
		write(buffer[:rem+1])
	}
	return s
}

func main() {
	n := 1000
	if len(os.Args) > 1 {
		n, _ = strconv.Atoi(os.Args[1])
	}
	repeat(">ONE Homo sapiens alu\n", n*2)
	iub := selectionTable("acgtBDHKMNRSVWY",
		[]float64{0.27, 0.12, 0.12, 0.27, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02, 0.02})
	seed := random(">TWO IUB ambiguity codes\n", 42, n*3, iub)
	homo := selectionTable("acgt", []float64{0.3029549426680, 0.1979883004921, 0.1975473066391, 0.3015094502008})
	random(">THREE Homo sapiens frequency\n", seed, n*5, homo)
}
