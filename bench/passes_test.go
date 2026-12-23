package main

import (
	"math/rand/v2"
	"path/filepath"
	"slices"
	"strings"
	"testing"
)

// TestPasses: BENCH_PASSES shares the rounds of a table out between passes, each adding its rounds
// to the results of the passes before it (SPEC §9.1, point 2).
func TestPasses(t *testing.T) {
	root := repo(t, "demo | 100 | 10 | go\n", map[string]string{
		"algos/demo/bin/rust.run": "echo\n",
		"algos/demo/bin/go.run":   "echo\n",
		"mocks/flaky":             flaky,
	})
	bin := filepath.Join(root, "algos/demo/bin")
	res := filepath.Join(root, "results/demo/results-multi")
	write(t, bin+"/c.run", root+"/mocks/flaky\n")
	t.Setenv("FLAKY_COUNT", root+"/flaky-count")
	t.Setenv("TABLE", "multi")
	t.Setenv("BENCH_SEED", "7")

	// Every pass one after the other: 6 rounds, 2 per pass, numbered on, each with its pass.
	t.Setenv("BENCH_PASSES", "3")
	if c := code("bench", "demo"); c != 0 {
		t.Fatalf("bench in 3 passes: %d", c)
	}
	b := readBench(t, res+".json")
	if md := b.Metadata; md.Rounds != 6 || md.Passes != 3 || md.Done != 3 || md.PerPass != 2 || md.Warmup != 1 || md.Seed != 7 || len(b.Results) != 2 {
		t.Fatalf("metadata: %+v, %d programs", md, len(b.Results))
	}
	for _, r := range b.Results {
		if len(r.Measurements) != 6 {
			t.Fatalf("%s: %d runs, want 6", r.Name, len(r.Measurements))
		}
		for i, m := range r.Measurements {
			if m.Round != i || m.Pass != i/2+1 || m.Wall.Value <= 0 {
				t.Errorf("%s, run %d: round %d, pass %d", r.Name, i, m.Round, m.Pass)
			}
		}
	}
	if md := read(t, res+".md"); !strings.Contains(md, "6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage)") {
		t.Errorf("markdown:\n%s", md)
	}
	// A pass that does not follow the passes measured is refused.
	t.Setenv("BENCH_PASS", "2")
	if c := code("bench", "demo"); c != 2 {
		t.Errorf("pass 2 after 3 passes: %d, want 2", c)
	}
	// One pass at a time: the first erases, the next ones add.
	t.Setenv("BENCH_PASS", "1")
	if c := code("bench", "demo"); c != 0 {
		t.Fatalf("pass 1: %d", c)
	}
	if b := readBench(t, res+".json"); b.Metadata.Done != 1 || b.Metadata.Rounds != 2 || len(b.Results[0].Measurements) != 2 {
		t.Errorf("after pass 1: %+v", b.Metadata)
	}
	t.Setenv("BENCH_PASS", "3")
	if c := code("bench", "demo"); c != 2 {
		t.Errorf("pass 3 after pass 1: %d, want 2", c)
	}
	// A program that fails in one pass leaves the table, and stays out in the passes after it.
	t.Setenv("BENCH_PASS", "2")
	t.Setenv("FLAKY_AFTER", "1")
	if c := code("bench", "demo"); c != 0 {
		t.Fatalf("pass 2: %d", c)
	}
	t.Setenv("FLAKY_AFTER", "")
	t.Setenv("BENCH_PASS", "3")
	if c := code("bench", "demo"); c != 0 {
		t.Fatalf("pass 3: %d", c)
	}
	b = readBench(t, res+".json")
	var names []string
	for _, r := range b.Results {
		names = append(names, r.Name)
		var passes []int
		for _, m := range r.Measurements {
			passes = append(passes, m.Pass)
		}
		if !slices.Equal(passes, []int{1, 1, 2, 2, 3, 3}) {
			t.Errorf("%s: passes of its runs %v", r.Name, passes)
		}
	}
	slices.Sort(names)
	if b.Metadata.Done != 3 || b.Metadata.Rounds != 6 || !slices.Equal(names, []string{"rust"}) {
		t.Errorf("after 3 passes: %+v, programs %v", b.Metadata, names)
	}
	if f := read(t, res+".failed"); !strings.HasPrefix(f, "c\t") || strings.Count(f, "\n") != 1 {
		t.Errorf("failed: %q", f)
	}
	// A pass after a change of a program is refused: the table is measured again from its first pass.
	t.Setenv("BENCH_PASS", "1")
	if c := code("bench", "demo"); c != 0 {
		t.Fatalf("pass 1 again: %d", c)
	}
	write(t, bin+"/rust.run", "/bin/echo\n")
	t.Setenv("BENCH_PASS", "2")
	if c := code("bench", "demo"); c != 2 {
		t.Errorf("pass 2 after a change of rust: %d, want 2", c)
	}
	// Settings refused.
	t.Setenv("BENCH_PASS", "")
	for _, tc := range [][2]string{{"7", ""}, {"0", ""}, {"2", "1"}} {
		t.Setenv("BENCH_PASSES", tc[0])
		t.Setenv("SMOKE", tc[1])
		if c := code("bench", "demo"); c != 2 {
			t.Errorf("BENCH_PASSES=%s SMOKE=%s: %d, want 2", tc[0], tc[1], c)
		}
	}
}

// TestBootGroups: the bootstrap draws the passes, then the rounds inside each one; in one pass it
// draws the rounds as before the passes.
func TestBootGroups(t *testing.T) {
	rounds := []int{0, 1, 2, 3, 4, 5}
	groups := passGroups(rounds, 2)
	if len(groups) != 3 || !slices.Equal(groups[1], []int{2, 3}) {
		t.Fatalf("groups %v", groups)
	}
	rng := rand.New(rand.NewPCG(1, 2))
	seen := map[int]bool{}
	for range 200 {
		s := bootGroups(groups, rng)
		if len(s) != 6 {
			t.Fatalf("resample %v", s)
		}
		for i := 0; i < 6; i += 2 {
			if s[i]/2 != s[i+1]/2 { // both rounds of a drawn pass come from it
				t.Fatalf("resample %v mixes passes", s)
			}
		}
		seen[s[0]/2] = true
	}
	if len(seen) != 3 {
		t.Errorf("passes drawn %v", seen)
	}
	// One pass: the same draws as the bootstrap of the rounds alone.
	a, b := rand.New(rand.NewPCG(3, 4)), rand.New(rand.NewPCG(3, 4))
	got := bootGroups(passGroups(rounds, 0), a)
	for i := range rounds {
		if want := rounds[b.IntN(len(rounds))]; got[i] != want {
			t.Fatalf("one pass: %v, draw %d want %d", got, i, want)
		}
	}
	if g := passGroups(rounds, 6); len(g) != 1 {
		t.Errorf("one pass of 6 rounds: %v", g)
	}
}
