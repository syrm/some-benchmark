package main

import (
	"os"
	"os/exec"
	"runtime"
	"strings"
	"testing"
)

// Linux: under a restricted affinity mask (taskset), BENCH_CPU pins the programs within that mask,
// and a budget the mask cannot hold is refused (exit status 2). The test runs itself again under
// taskset -c CPU, CPU being the first allowed one, since the mask is read from the process.
func TestPinAffinity(t *testing.T) {
	cpu := os.Getenv("BENCH_AFFINITY_CPU")
	if cpu == "" {
		if runtime.GOOS != "linux" {
			t.Skip("Linux only")
		}
		for _, tool := range []string{"taskset", "lscpu"} {
			if _, err := exec.LookPath(tool); err != nil {
				t.Skip(tool + " not found")
			}
		}
		first, _, _ := strings.Cut(allowedCPUs(t), ",")
		first, _, _ = strings.Cut(first, "-")
		cmd := exec.Command("taskset", "-c", first, os.Args[0], "-test.run=^TestPinAffinity$")
		cmd.Env = append(os.Environ(), "BENCH_AFFINITY_CPU="+first)
		if out, err := cmd.CombinedOutput(); err != nil {
			t.Fatalf("under taskset -c %s: %v\n%s", first, err, out)
		}
		return
	}
	// Here, under taskset -c CPU: the program prints the CPUs it may run on.
	repo(t, "demo | - | - | -\n", map[string]string{
		"read-affinity":           "#!/bin/sh\nawk '/^Cpus_allowed_list:/ {print $2}' /proc/self/status\n",
		"algos/demo/expected.txt": cpu + "\n",
		"algos/demo/bin/rust.run": "",
	})
	root, _ := os.Getwd()
	write(t, root+"/algos/demo/bin/rust.run", root+"/read-affinity\n")
	t.Setenv("BENCH_PIN", "1")
	t.Setenv("BENCH_CPU", "1")
	if c := code("check-quick", "demo"); c != 0 {
		t.Errorf("BENCH_CPU=1 within CPU %s: %d, want 0 (pinned to %s)", cpu, c, cpu)
	}
	t.Setenv("BENCH_CPU", "2")
	if c := code("check-quick", "demo"); c != 2 {
		t.Errorf("BENCH_CPU=2 within one CPU: %d, want 2", c)
	}
}

// allowedCPUs is the Cpus_allowed_list of this process.
func allowedCPUs(t *testing.T) string {
	t.Helper()
	for l := range strings.Lines(read(t, "/proc/self/status")) {
		if v, ok := strings.CutPrefix(l, "Cpus_allowed_list:"); ok {
			return strings.TrimSpace(v)
		}
	}
	t.Fatal("no Cpus_allowed_list in /proc/self/status")
	return ""
}
