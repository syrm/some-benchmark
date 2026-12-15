package proc

import (
	"bufio"
	"fmt"
	"os"
	"os/exec"
	"slices"
	"strconv"
	"strings"
)

// Pin returns the logical CPUs (a taskset list) to pin n threads to on this machine (Linux): see
// PinCPUs, with the affinity mask of this process and the topology that lscpu gives.
func Pin(n int) (string, error) {
	status, err := os.ReadFile("/proc/self/status")
	if err != nil {
		return "", err
	}
	allowed := ""
	for l := range strings.Lines(string(status)) {
		if v, ok := strings.CutPrefix(l, "Cpus_allowed_list:"); ok {
			allowed = strings.TrimSpace(v)
		}
	}
	topology, err := exec.Command("lscpu", "-p=CPU,CORE").Output()
	if err != nil {
		return "", fmt.Errorf("lscpu: %w", err)
	}
	return PinCPUs(n, allowed, string(topology))
}

// PinCPUs returns the logical CPUs to pin n threads to, among the CPUs of allowed (a list such as
// "0-3,8"): one per physical core (its lowest CPU), skipping the first core when there are more
// cores than n (left to the system), then SMT siblings when n exceeds the cores. topology is the
// output of lscpu -p=CPU,CORE. It fails when fewer than n CPUs are allowed.
func PinCPUs(n int, allowed, topology string) (string, error) {
	usable := map[int]bool{}
	for r := range strings.SplitSeq(allowed, ",") {
		lo, hi, _ := strings.Cut(r, "-")
		a, err1 := strconv.Atoi(lo)
		b, err2 := strconv.Atoi(hi)
		if hi == "" {
			b, err2 = a, nil
		}
		if err1 != nil || err2 != nil {
			return "", fmt.Errorf("affinity mask: %q", allowed)
		}
		for cpu := a; cpu <= b; cpu++ {
			usable[cpu] = true
		}
	}
	type cpuCore struct{ cpu, core int }
	var all []cpuCore
	sc := bufio.NewScanner(strings.NewReader(topology))
	for sc.Scan() {
		if strings.HasPrefix(sc.Text(), "#") {
			continue
		}
		c, k, _ := strings.Cut(sc.Text(), ",")
		cpu, err1 := strconv.Atoi(c)
		core, err2 := strconv.Atoi(k)
		if err1 == nil && err2 == nil && usable[cpu] {
			all = append(all, cpuCore{cpu, core})
		}
	}
	slices.SortFunc(all, func(a, b cpuCore) int {
		if a.core != b.core {
			return a.core - b.core
		}
		return a.cpu - b.cpu
	})
	var firsts, siblings []string
	for i, c := range all {
		if i == 0 || all[i-1].core != c.core {
			firsts = append(firsts, strconv.Itoa(c.cpu))
		} else {
			siblings = append(siblings, strconv.Itoa(c.cpu))
		}
	}
	if len(firsts) > n {
		firsts = firsts[1:]
	}
	cpus := append(firsts, siblings...)
	if len(cpus) < n {
		return "", fmt.Errorf("cannot pin %d CPUs within the allowed affinity mask", n)
	}
	return strings.Join(cpus[:n], ","), nil
}
