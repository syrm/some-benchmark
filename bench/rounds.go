package main

import (
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"time"

	"github.com/syrm/roundbench/proc"
	"github.com/syrm/roundbench/runner"
	"github.com/syrm/roundbench/stats"
	"somebenchmark/bench/internal/suite"
	"somebenchmark/bench/internal/ui"
)

// The measurement of a table (SPEC §9.1, point 2 and 3), in one or more passes (BENCH_PASSES): each
// pass a warmup round that is not counted, then its share of the rounds; a round runs each admitted
// program once, in an order drawn at random for that round. Each run is a new process, its standard input redirected from the input file and its
// output written to a file in memory (tmpfs), whose SHA-256 is checked after the run, out of the
// measured time: a single wrong output, failure or run over MAX_TIME leaves the program out of the
// table. The size of the environment changes at each run (BENCH_PAD, 0 to maxPad bytes) and address
// space randomization stays on, so that the layout of the stack and code is noise, not a bias. The
// empty program runs without randomization (launch -R): no hot loop for the layout to bias, and its
// peak resident set, the fixed part of every measurement, is then exact rather than moved by 100 to
// 170 KiB from run to run.
//
// The passes of a table run at different moments (make bench-all measures every algorithm once, then
// again): the state of the machine (page cache, memory, temperature, what ran before) changes
// between them more than inside one, so that rounds measured together look more alike than rounds
// of another moment. Each pass adds its rounds to the results of the previous ones, numbered on, and
// the confidence intervals draw the passes first, then the rounds inside each one (bootGroups, after
// Kalibera and Jones, 2013), so that they take that variation in.

// maxPad is the largest padding of the environment, in bytes.
const maxPad = runner.MaxPad

// minRounds is the number of rounds of SPEC §9.1 (at least 10, 6 for the moment: the fewest with a
// 95 % interval of the median, 96.9 % from the fastest to the slowest); BENCH_RUNS may ask for more.
const minRounds = 6

// measurement is the result of the rounds of a table: the runs of each program left in it, round
// by round (every program has one run per round), and the programs it left out.
type measurement struct {
	Seed     uint64
	Rounds   int // counted rounds, of every pass measured
	Passes   int // passes of the table (BENCH_PASSES)
	Done     int // passes measured
	PerPass  int // counted rounds of each pass
	Warmup   int // of each pass
	Start    time.Time
	Results  []*programRuns
	Table    string       // the table measured
	NoASLR   bool         // runs without address space randomization: the empty program only (SPEC §9.1, point 3)
	OptCheck []optVerdict // of the opt table: the rule "Jamais moins bien en mémoire × temps" (optCheck)
	slow     []string
	failed   []string
}

type programRuns struct {
	run  suite.Run
	cmd  string
	runs []runSample
}

type runSample = runner.Sample

// rounds measures the programs t admitted, on the workload w: pass number pass of passes, its
// perPass counted rounds numbered from (pass-1) × perPass, the order and padding drawn from seed
// (0: a new one) and the pass (runner.Measure).
func (s *session) rounds(w workload, t *trial, tmp string, seed uint64, pass, passes, perPass int) (*measurement, error) {
	m := &measurement{Rounds: perPass, Passes: passes, Done: 1, PerPass: perPass, Warmup: 1,
		NoASLR: s.algo.Name == startupAlgo}
	if s.smoke {
		m.Warmup = 0
	}
	// Every run goes through the launcher, so that its peak resident set is the program's alone.
	launcher, err := proc.Launcher(filepath.Join(s.root, "bench", "bin"))
	if err != nil {
		return nil, exitf(2, "%v", err)
	}
	limit, err := time.ParseDuration(t.maxTime + "s")
	if err != nil {
		return nil, err
	}
	cmds := make([]runner.Command, len(t.measured))
	byName := map[string]suite.Run{}
	for i, r := range t.measured {
		cmds[i] = runner.Command{Name: r.Label, Argv: append(slices.Clone(s.prefix), r.Argv(w.args)...), Stdin: w.input}
		byName[r.Label] = r
	}
	// Pass 1 draws as a measurement in one pass; every other pass on a stream of its own.
	o := runner.Options{Warmup: m.Warmup, Rounds: perPass, Seed: seed, Stream: uint64(pass - 1),
		First: (pass - 1) * perPass, Pass: pass, Timeout: limit, Launcher: launcher, NoASLR: m.NoASLR,
		Expected: t.hash, TmpDir: tmp, Log: logEvent}
	if passes > 1 {
		o.Desc = fmt.Sprintf(", pass %d/%d", pass, passes)
	}
	rm, err := runner.Measure(cmds, o)
	if err != nil {
		return nil, err
	}
	m.Seed, m.Start, m.slow, m.failed = rm.Seed, rm.Start, rm.Slow, rm.Failed
	for _, r := range rm.Results {
		run := byName[r.Command.Name]
		m.Results = append(m.Results, &programRuns{run: run, cmd: strings.TrimSpace(run.Command + " " + w.args), runs: r.Runs})
	}
	return m, nil
}

// logEvent shows a message of runner.Measure, in the colour of its kind.
func logEvent(e runner.Event, msg string) {
	color := map[runner.Event]string{runner.Round: ui.Dim, runner.Slow: ui.Yellow, runner.Failed: ui.Red, runner.Warning: ui.Yellow}[e]
	ui.Log("%s%s%s", color, msg, ui.Reset)
}

// median of values (sorted in place).
func median(v []float64) float64 { return stats.Median(v) }

// medianCI is the 95 % confidence interval of the median of n runs (stats.MedianCI).
func medianCI(n int) (int, int) { return stats.MedianCI(n) }

// jsonValue is a value with its unit, as hyperfine exports it.
type jsonValue struct {
	Value float64 `json:"value"`
	Unit  string  `json:"unit"`
}

type jsonMedian struct {
	Median float64 `json:"median"`
	Low    float64 `json:"ci95_low,omitempty"`
	High   float64 `json:"ci95_high,omitempty"`
}

// writeJSON writes the measurement in the shape of a hyperfine export (schema 2, which the report
// reads), with the round, the place in the round and the padding of each run, and the seed.
func (m *measurement) writeJSON(path string) error {
	type meas struct {
		Round  int       `json:"round"`
		Pass   int       `json:"pass"`
		Order  int       `json:"order"`
		Pad    int       `json:"env_pad"`
		Wall   jsonValue `json:"time_wall_clock"`
		CPU    jsonValue `json:"time_cpu"`
		User   jsonValue `json:"time_user"`
		Sys    jsonValue `json:"time_system"`
		Mem    jsonValue `json:"memory_peak_resident"`
		Status int       `json:"exit_code"`
	}
	type result struct {
		Command string `json:"command"`
		Name    string `json:"name"`
		Summary struct {
			Wall jsonMedian `json:"time_wall_clock"`
			CPU  jsonMedian `json:"time_cpu"`
			Mem  jsonMedian `json:"memory_peak_resident"`
		} `json:"summary"`
		Measurements []meas `json:"measurements"`
	}
	doc := struct {
		Schema   int `json:"schema_version"`
		Metadata struct {
			Tool      string       `json:"tool"`
			Rules     int          `json:"rules"`
			Seed      uint64       `json:"seed"`
			Rounds    int          `json:"rounds"`
			Passes    int          `json:"passes"`
			Done      int          `json:"passes_done"`
			PerPass   int          `json:"rounds_per_pass"`
			Warmup    int          `json:"warmup"`
			MaxPad    int          `json:"env_pad_max"`
			NoASLR    bool         `json:"no_aslr,omitempty"`
			Start     string       `json:"start_time"`
			Witnesses []string     `json:"witnesses,omitempty"`
			OptCheck  []optVerdict `json:"opt_check,omitempty"`
		} `json:"metadata"`
		Primary string   `json:"primary_metric"`
		Results []result `json:"results"`
	}{Schema: 2, Primary: "time_wall_clock", Results: []result{}}
	doc.Metadata.Tool, doc.Metadata.Rules, doc.Metadata.Seed = "bench", measureRules, m.Seed
	doc.Metadata.Rounds, doc.Metadata.Warmup, doc.Metadata.MaxPad = m.Rounds, m.Warmup, maxPad
	doc.Metadata.Passes, doc.Metadata.Done, doc.Metadata.PerPass = m.Passes, m.Done, m.PerPass
	doc.Metadata.NoASLR = m.NoASLR
	doc.Metadata.Start = m.Start.Format(time.RFC3339)
	doc.Metadata.OptCheck = m.OptCheck
	for _, p := range m.Results {
		if isWitness(m.Table, p.run.Label) {
			doc.Metadata.Witnesses = append(doc.Metadata.Witnesses, p.run.Label)
		}
	}
	for _, p := range m.Results {
		r := result{Command: p.cmd, Name: p.run.Label}
		var wall, cpu, mem []float64
		for _, s := range p.runs {
			x := meas{Round: s.Round, Pass: s.Pass, Order: s.Order, Pad: s.Pad, Status: s.Code,
				Wall: jsonValue{s.Wall.Seconds(), "second"}, CPU: jsonValue{(s.User + s.Sys).Seconds(), "second"},
				User: jsonValue{s.User.Seconds(), "second"}, Sys: jsonValue{s.Sys.Seconds(), "second"},
				Mem: jsonValue{float64(s.MaxRSS), "byte"}}
			r.Measurements = append(r.Measurements, x)
			wall, cpu, mem = append(wall, x.Wall.Value), append(cpu, x.CPU.Value), append(mem, x.Mem.Value)
		}
		r.Summary.Wall, r.Summary.CPU, r.Summary.Mem = summary(wall), summary(cpu), summary(mem)
		doc.Results = append(doc.Results, r)
	}
	b, err := json.MarshalIndent(doc, "", "  ")
	if err != nil {
		return err
	}
	return os.WriteFile(path, append(b, '\n'), 0o644)
}

// summary is the median of values and its 95 % confidence interval (none under 6 values).
func summary(v []float64) jsonMedian {
	s := slices.Clone(v)
	out := jsonMedian{Median: median(s)}
	if lo, hi := medianCI(len(s)); lo > 0 {
		out.Low, out.High = s[lo-1], s[hi-1]
	}
	return out
}

// markdown is the table of the measurement: one line per program, by median wall time.
func (m *measurement) markdown() string {
	var b strings.Builder
	if m.Passes > 1 {
		fmt.Fprintf(&b, "%d manches en %d passages sur %d (%d manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine %d).\n\n",
			m.Rounds, m.Done, m.Passes, m.PerPass, m.Seed)
	} else {
		fmt.Fprintf(&b, "%d manches (+%d d'échauffement), ordre tiré au hasard à chaque manche (graine %d).\n\n", m.Rounds, m.Warmup, m.Seed)
	}
	b.WriteString("| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |\n|:---|---:|---:|---:|---:|---:|---:|\n")
	type line struct {
		name           string
		wall, cpu, mem jsonMedian
		lo, hi         float64
	}
	var lines []line
	for _, p := range m.Results {
		var wall, cpu, mem []float64
		for _, s := range p.runs {
			wall, cpu, mem = append(wall, s.Wall.Seconds()), append(cpu, (s.User+s.Sys).Seconds()), append(mem, float64(s.MaxRSS)/(1<<20))
		}
		name := "`" + p.run.Label + "`"
		if isWitness(m.Table, p.run.Label) {
			name += " (témoin, non classé)"
		}
		l := line{name: name, wall: summary(wall), cpu: summary(cpu), mem: summary(mem)}
		if len(wall) > 0 {
			l.lo, l.hi = slices.Min(wall), slices.Max(wall)
		}
		lines = append(lines, l)
	}
	slices.SortFunc(lines, func(a, b line) int { return cmpFloat(a.wall.Median, b.wall.Median) })
	for _, l := range lines {
		ci := "–"
		if l.wall.High > 0 {
			ci = fmt.Sprintf("%.3f – %.3f", l.wall.Low, l.wall.High)
		}
		fmt.Fprintf(&b, "| %s | %.3f | %s | %.3f | %.3f | %.3f | %.1f |\n", l.name, l.wall.Median, ci, l.lo, l.hi, l.cpu.Median, l.mem.Median)
	}
	return b.String()
}

func cmpFloat(a, b float64) int {
	switch {
	case a < b:
		return -1
	case a > b:
		return 1
	}
	return 0
}
