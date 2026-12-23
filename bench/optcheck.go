package main

import (
	"fmt"
	"math/rand/v2"
	"os"
	"path/filepath"
	"slices"
	"strings"

	"somebenchmark/bench/internal/suite"
	"somebenchmark/bench/internal/ui"
)

// The rule "Jamais moins bien en mémoire × temps" of SPEC §5.4: an opt program must have a lower
// memory × time (§9.3: wall time × peak RSS of each round, the median of the rounds) than the best
// single or multi program of its language (its witnesses, see witnesses), the one of lowest memory
// × time, measured together on the opt size, by 3 % at least and with the 95 % confidence interval
// of the ratio entirely under 1 (§10). The exception, a language where no family of §5.4 gains 3 %
// of memory × time (trials in JOURNAL.md), is a copy of the best witness, listed in optCopiesFile.

// optCopiesFile lists, at the root, the opt programs that are a copy of their single or multi
// program: one line "ALGO LABEL: reason", as report-exclude.txt, the reason pointing to JOURNAL.md.
const optCopiesFile = "opt-copies.txt"

// optGain is the smallest gain of memory × time of an opt program on its best witness (§5.4: 3 %).
const optGain = 0.03

// optBoot is the number of bootstrap resamples of the ratio (§10, point 3).
const optBoot = 1000

// optVerdict is the check of one opt program, written into the results of the opt table.
type optVerdict struct {
	Program string `json:"program"`
	// Metric is the quantity compared: "memory_x_time". Absent from the verdicts measured before
	// the rule of memory × time, which compared the wall time (statuses "faster" and "not-faster").
	Metric  string  `json:"metric,omitempty"`
	Witness string  `json:"witness,omitempty"` // the single or multi program of its language of lowest memory × time
	Ratio   float64 `json:"ratio,omitempty"`   // median memory × time of the opt program / of the witness
	Low     float64 `json:"ci95_low,omitempty"`
	High    float64 `json:"ci95_high,omitempty"`
	// Status: "better" (conforming), "copy" (listed in optCopiesFile, conforming by the exception),
	// "not-better" (not conforming: under 3 % or a confidence interval reaching 1), "no-witness" (no
	// single or multi program of its language left in the measurement).
	Status string `json:"status"`
	Reason string `json:"reason,omitempty"` // of a copy, from optCopiesFile
}

// optCopies reads optCopiesFile: for each "ALGO LABEL", its reason.
func optCopies(root string) map[string]string {
	out := map[string]string{}
	b, _ := os.ReadFile(filepath.Join(root, optCopiesFile))
	for l := range strings.Lines(string(b)) {
		l = strings.TrimSpace(l)
		if l == "" || strings.HasPrefix(l, "#") {
			continue
		}
		if key, reason, ok := strings.Cut(l, ":"); ok && len(strings.Fields(key)) == 2 {
			out[strings.Join(strings.Fields(key), " ")] = strings.TrimSpace(reason)
		}
	}
	return out
}

// optCheck checks every opt program of the measurement of the opt table against its witnesses.
func (s *session) optCheck(m *measurement) []optVerdict {
	memTime := map[string]map[int]float64{} // label → round → memory × time, in MiB·s
	med := map[string]float64{}
	for _, p := range m.Results {
		memTime[p.run.Label] = map[int]float64{}
		var v []float64
		for _, r := range p.runs {
			x := r.Wall.Seconds() * float64(r.MaxRSS) / (1 << 20)
			memTime[p.run.Label][r.Round] = x
			v = append(v, x)
		}
		med[p.run.Label] = median(v)
	}
	copies := optCopies(s.root)
	rng := rand.New(rand.NewPCG(m.Seed, 0x5eed0c7))
	var out []optVerdict
	for _, p := range m.Results {
		label := p.run.Label
		if isWitness("opt", label) {
			continue
		}
		v := optVerdict{Program: label, Metric: "memory_x_time"}
		if reason, ok := copies[s.algo.Name+" "+label]; ok {
			v.Status, v.Reason = "copy", reason
		}
		lang := suite.LangOf(label)
		for _, q := range m.Results {
			w := q.run.Label
			if isWitness("opt", w) && suite.LangOf(w) == lang && (v.Witness == "" || med[w] < med[v.Witness]) {
				v.Witness = w
			}
		}
		if v.Witness == "" {
			if v.Status == "" {
				v.Status = "no-witness"
			}
			out = append(out, v)
			continue
		}
		v.Ratio = med[label] / med[v.Witness]
		v.Low, v.High = bootRatio(memTime[label], memTime[v.Witness], m.PerPass, rng)
		if v.Status == "" {
			v.Status = "not-better"
			if v.Ratio <= 1-optGain && v.High > 0 && v.High < 1 {
				v.Status = "better"
			}
		}
		out = append(out, v)
	}
	return out
}

// bootRatio is the 95 % confidence interval of median(a) / median(b) by the bootstrap of §10, a and
// b by round: the rounds drawn with replacement, the two programs of a round kept together; with
// rounds in passes of perPass rounds (round r in pass r / perPass; 0: one pass), the passes drawn
// first, then the rounds inside each one (bootGroups). 0, 0 without rounds in common.
func bootRatio(a, b map[int]float64, perPass int, rng *rand.Rand) (float64, float64) {
	var rounds []int
	for r := range a {
		if _, ok := b[r]; ok {
			rounds = append(rounds, r)
		}
	}
	if len(rounds) == 0 {
		return 0, 0
	}
	slices.Sort(rounds)
	groups := passGroups(rounds, perPass)
	ratios := make([]float64, optBoot)
	var x, y []float64
	for i := range ratios {
		x, y = x[:0], y[:0]
		for _, r := range bootGroups(groups, rng) {
			x, y = append(x, a[r]), append(y, b[r])
		}
		ratios[i] = median(x) / median(y)
	}
	slices.Sort(ratios)
	return ratios[optBoot*25/1000], ratios[optBoot*975/1000-1]
}

// passGroups splits sorted rounds by pass: round r in pass r / perPass; one group when perPass is 0.
func passGroups(rounds []int, perPass int) [][]int {
	if perPass <= 0 {
		return [][]int{rounds}
	}
	var groups [][]int
	for i, r := range rounds {
		if i == 0 || r/perPass != rounds[i-1]/perPass {
			groups = append(groups, nil)
		}
		groups[len(groups)-1] = append(groups[len(groups)-1], r)
	}
	return groups
}

// bootGroups is one resample of the rounds of groups (the passes), as many as there are rounds: a
// pass drawn with replacement for each pass, then rounds drawn with replacement inside it, as many
// as it has (two-stage bootstrap, Kalibera and Jones, 2013). One pass: the rounds drawn with
// replacement, as a measurement in one pass is resampled.
func bootGroups(groups [][]int, rng *rand.Rand) []int {
	var out []int
	for range groups {
		g := groups[0]
		if len(groups) > 1 {
			g = groups[rng.IntN(len(groups))]
		}
		for range g {
			out = append(out, g[rng.IntN(len(g))])
		}
	}
	return out
}

// logOptCheck prints the verdicts and returns them as lines of the markdown of the table.
func logOptCheck(vs []optVerdict) string {
	if len(vs) == 0 {
		return ""
	}
	var b strings.Builder
	b.WriteString("\nContrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.\n\n| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |\n|:---|:---|---:|---:|:---|\n")
	for _, v := range vs {
		verdict := map[string]string{"better": "conforme", "copy": "copie justifiée : " + v.Reason,
			"not-better": "non conforme : moins de 3 % de gain ou IC qui atteint 1", "no-witness": "sans témoin"}[v.Status]
		ratio, ci := "–", "–"
		if v.Ratio > 0 {
			ratio = fmt.Sprintf("%.3f", v.Ratio)
		}
		if v.High > 0 {
			ci = fmt.Sprintf("%.3f – %.3f", v.Low, v.High)
		}
		fmt.Fprintf(&b, "| `%s` | `%s` | %s | %s | %s |\n", v.Program, or(v.Witness, "–"), ratio, ci, verdict)
		color := map[string]string{"better": ui.Green, "copy": ui.Green, "not-better": ui.Red, "no-witness": ui.Yellow}[v.Status]
		ui.Log("%s%s: %s × %s (IC %s): %s%s", color, v.Program, ratio, or(v.Witness, "–"), ci, verdict, ui.Reset)
	}
	return b.String()
}
