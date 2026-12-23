package main

import (
	"encoding/json"
	"os"
	"slices"
	"strings"
	"time"

	"somebenchmark/bench/internal/proc"
)

// The passes of a table (SPEC §9.1, point 2): BENCH_PASSES shares the rounds of a table out between
// passes, each with its own trial and warmup, measured at different moments of a run. The first pass
// writes the results as a measurement in one pass does; each next one reads them back (previousPass),
// measures its rounds and writes the results again with every round of the passes measured so far
// (mergePasses). A pass adds to the results of the same table only: same programs, size, settings
// and machine (its fingerprint, results .fp), and the passes before it; otherwise it stops, and the
// table is measured again from its first pass.

// perPass is the number of counted rounds of each pass: the rounds shared out between the passes,
// rounded up, so that a table never has fewer than BENCH_RUNS rounds.
func (c *config) perPass() int {
	return (c.nRounds + c.passes - 1) / c.passes
}

// previous is what a pass takes from the passes measured before it.
type previous struct {
	m       *measurement
	slow    []string
	failed  []string
	maxTime string // MAX_TIME of the first pass: every pass leaves out on the same limit
}

// previousPass reads the results res (without extension) of the passes before pass: they must have
// the fingerprint fp and pass-1 passes of perPass rounds each, of the same BENCH_PASSES.
func (s *session) previousPass(res, fp string, pass, perPass int) (*previous, error) {
	again := "measure the table again from its first pass (BENCH_PASS=1)"
	b, err := os.ReadFile(res + ".fp")
	if err != nil {
		return nil, exitf(2, "pass %d of %s: no results of the passes before it: %s", pass, s.rel(res), again)
	}
	if strings.TrimSpace(string(b)) != fp {
		return nil, exitf(2, "pass %d of %s: the programs, the size, the settings or the machine changed since the passes before it: %s", pass, s.rel(res), again)
	}
	var doc struct {
		Metadata struct {
			Seed    uint64 `json:"seed"`
			Rounds  int    `json:"rounds"`
			Passes  int    `json:"passes"`
			Done    int    `json:"passes_done"`
			PerPass int    `json:"rounds_per_pass"`
			Warmup  int    `json:"warmup"`
			NoASLR  bool   `json:"no_aslr"`
			Start   string `json:"start_time"`
		} `json:"metadata"`
		Results []struct {
			Command      string `json:"command"`
			Name         string `json:"name"`
			Measurements []struct {
				Round, Pass, Order int
				Pad                int       `json:"env_pad"`
				Wall               jsonValue `json:"time_wall_clock"`
				User               jsonValue `json:"time_user"`
				Sys                jsonValue `json:"time_system"`
				Mem                jsonValue `json:"memory_peak_resident"`
				Status             int       `json:"exit_code"`
			} `json:"measurements"`
		} `json:"results"`
	}
	if b, err = os.ReadFile(res + ".json"); err == nil {
		err = json.Unmarshal(b, &doc)
	}
	if err != nil {
		return nil, exitf(2, "pass %d of %s: %v: %s", pass, s.rel(res), err, again)
	}
	md := doc.Metadata
	if md.Passes != s.passes || md.Done != pass-1 || md.PerPass != perPass || md.Rounds != md.Done*perPass {
		return nil, exitf(2, "pass %d of %s: the results hold %d of %d passes of %d rounds (BENCH_PASSES=%d, %d rounds each): %s",
			pass, s.rel(res), md.Done, md.Passes, md.PerPass, s.passes, perPass, again)
	}
	start, _ := time.Parse(time.RFC3339, md.Start)
	m := &measurement{Seed: md.Seed, Rounds: md.Rounds, Passes: md.Passes, Done: md.Done, PerPass: md.PerPass,
		Warmup: md.Warmup, Start: start, NoASLR: md.NoASLR}
	for _, r := range doc.Results {
		p := &programRuns{cmd: r.Command}
		p.run.Label = r.Name
		for _, x := range r.Measurements {
			p.runs = append(p.runs, runSample{Round: x.Round, Pass: x.Pass, Order: x.Order, Pad: x.Pad, Sample: proc.Sample{
				Wall: seconds2d(x.Wall.Value), User: seconds2d(x.User.Value), Sys: seconds2d(x.Sys.Value),
				MaxRSS: int64(x.Mem.Value), Code: x.Status}})
		}
		m.Results = append(m.Results, p)
	}
	prev := &previous{m: m, slow: fileLines(res + ".slow"), failed: fileLines(res + ".failed")}
	env, _ := os.ReadFile(res + ".env")
	for l := range strings.Lines(string(env)) {
		if v, ok := strings.CutPrefix(strings.TrimSpace(l), "MAX_TIME="); ok {
			prev.maxTime = v
		}
	}
	if prev.maxTime == "" {
		return nil, exitf(2, "pass %d of %s: no MAX_TIME in the results .env: %s", pass, s.rel(res), again)
	}
	return prev, nil
}

// mergePasses adds the rounds of the pass cur to those of the passes before it: a program stays in
// the table only when it was measured in every pass (one left out in a pass is in its .slow or
// .failed, which keep those of every pass).
func mergePasses(prev *previous, cur *measurement) *measurement {
	before := map[string]*programRuns{}
	for _, p := range prev.m.Results {
		before[p.run.Label] = p
	}
	m := *cur
	m.Seed, m.Start, m.Warmup = prev.m.Seed, prev.m.Start, prev.m.Warmup
	m.Rounds, m.Done = prev.m.Rounds+cur.Rounds, prev.m.Done+1
	m.Results = nil
	for _, p := range cur.Results {
		if b := before[p.run.Label]; b != nil {
			m.Results = append(m.Results, &programRuns{run: p.run, cmd: p.cmd, runs: append(slices.Clone(b.runs), p.runs...)})
		}
	}
	return &m
}

// union is the lines of a, then those of b not in a.
func union(a, b []string) []string {
	out := slices.Clone(a)
	for _, x := range b {
		if !slices.Contains(out, x) {
			out = append(out, x)
		}
	}
	return out
}

// fileLines is the non-empty lines of a file, none when it is missing.
func fileLines(path string) []string {
	b, _ := os.ReadFile(path)
	var out []string
	for l := range strings.Lines(string(b)) {
		if l = strings.TrimRight(l, "\n"); l != "" {
			out = append(out, l)
		}
	}
	return out
}

// seconds2d is a duration of s seconds, to the nanosecond.
func seconds2d(s float64) time.Duration {
	return time.Duration(s*1e9 + 0.5)
}
