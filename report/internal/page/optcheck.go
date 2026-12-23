package page

import (
	"math/rand/v2"
	"slices"
)

// The rule "Jamais moins bien en mémoire × temps" of SPEC §5.4, as bench/optcheck.go applies it: an
// opt program must have a lower memory × time than the best single or multi program of its language,
// by 3 % at least, with the 95 % confidence interval of the ratio entirely under 1; a copy listed in
// opt-copies.txt is allowed to stay with its reason. bench writes the verdict into the results; the
// results measured before that rule carry a verdict on the wall time, which recheckOpt replaces by
// the verdict of memory × time, computed from the runs of the same results.

// optGain is the smallest gain of memory × time of an opt program on its best witness (§5.4: 3 %).
const optGain = 0.03

// optBoot is the number of bootstrap resamples of the ratio (§10, point 3), as in bench.
const optBoot = 1000

// recheckOpt replaces, in a row of the opt table, each verdict measured before the rule of memory ×
// time (no Metric) by the verdict of memory × time, from the runs of the row; copies are those of
// opt-copies.txt now (copies: "algo label" → reason).
func recheckOpt(r *Row, copies map[string]string) {
	held := map[string]OptVerdict{}
	for _, v := range r.OptCheck {
		held[v.Program] = v
	}
	med := map[string]float64{}
	for label, runs := range r.memTime {
		v := make([]float64, 0, len(runs))
		for _, x := range runs {
			v = append(v, x)
		}
		med[label] = medianOf(v)
	}
	rng := rand.New(rand.NewPCG(r.Seed, 0x5eed0c7))
	var out []OptVerdict
	for _, p := range r.Programs {
		old, ok := held[p.Name]
		if ok && old.Metric != "" {
			out = append(out, old) // measured under the rule of memory × time by bench
			continue
		}
		v := OptVerdict{Program: p.Name, Metric: "memory_x_time", Recomputed: true}
		sameLang := false // a witness of its language was measured, with or without memory
		for _, w := range r.Witnesses {
			if w.Lang != p.Lang {
				continue
			}
			sameLang = true
			if med[w.Name] > 0 && (v.Witness == "" || med[w.Name] < med[v.Witness]) {
				v.Witness = w.Name
			}
		}
		if med[p.Name] == 0 || (v.Witness == "" && sameLang) {
			// Runs without memory: nothing to recompute, the verdict on the wall time stays, marked.
			if ok {
				out = append(out, old)
			}
			continue
		}
		if reason, isCopy := copies[r.Algo+" "+p.Name]; isCopy {
			v.Status, v.Reason = "copy", reason
		}
		if v.Witness == "" {
			if v.Status == "" {
				v.Status = "no-witness"
			}
			out = append(out, v)
			continue
		}
		v.Ratio = med[p.Name] / med[v.Witness]
		v.Low, v.High = bootRatio(r.memTime[p.Name], r.memTime[v.Witness], r.PerPass, rng)
		if v.Status == "" {
			v.Status = "not-better"
			if v.Ratio <= 1-optGain && v.High > 0 && v.High < 1 {
				v.Status = "better"
			}
		}
		out = append(out, v)
	}
	r.OptCheck = out
}

// optBetter says whether a verdict shows its opt program better than its best witness: a copy, or a
// program left without witness, is not, and the report says why it stays.
func optBetter(v *OptVerdict) bool {
	return v.Status == "better" || v.Status == "faster"
}

// medianOf is the median of v (sorted in place); 0 when empty.
func medianOf(v []float64) float64 {
	if len(v) == 0 {
		return 0
	}
	slices.Sort(v)
	n := len(v)
	if n%2 == 1 {
		return v[n/2]
	}
	return (v[n/2-1] + v[n/2]) / 2
}

// bootRatio is the 95 % confidence interval of median(a) / median(b) by the bootstrap of §10, as
// bench/optcheck.go computes it: the rounds drawn with replacement, the two programs of a round kept
// together; with rounds in passes of perPass rounds (0: one pass), the passes drawn first, then the
// rounds inside each one. 0, 0 without rounds in common.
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
		ratios[i] = medianOf(x) / medianOf(y)
	}
	slices.Sort(ratios)
	return ratios[optBoot*25/1000], ratios[optBoot*975/1000-1]
}

// passGroups splits sorted rounds by pass: round r in pass r / perPass; one group when perPass is 0
// (as bench/optcheck.go).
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

// bootGroups is one resample of the rounds of groups: a pass drawn with replacement for each pass,
// then its rounds drawn with replacement; one pass: the rounds drawn with replacement (as
// bench/optcheck.go).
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

// optMark is the short mark of an opt program whose number is not better than its witness, shown
// in its cell of the grid: "copie" for a copy allowed by opt-copies.txt, "sans témoin" for a program
// whose witnesses were not measured; "" for a program better than its witness (or not conforming,
// which leaves the ranking anyway).
func optMark(v *OptVerdict) string {
	switch {
	case optBetter(v), optFails(v):
		return ""
	case v.Status == "copy":
		return "copie"
	}
	return "sans témoin"
}
