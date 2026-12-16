package main

import (
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"io"
	"os"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
	"time"

	"somebenchmark/bench/internal/ui"
)

// repo makes a repository in a temporary directory, with bench-sizes.txt and the files given
// (path: content; a content starting with #! is an executable), and runs the tests in it.
func repo(t *testing.T, sizes string, files map[string]string) string {
	t.Helper()
	ui.Out = io.Discard
	root := t.TempDir()
	files["bench-sizes.txt"] = sizes
	for path, text := range files {
		p := filepath.Join(root, path)
		if err := os.MkdirAll(filepath.Dir(p), 0o755); err != nil {
			t.Fatal(err)
		}
		mode := os.FileMode(0o644)
		if strings.HasPrefix(text, "#!") {
			mode = 0o755
		}
		if err := os.WriteFile(p, []byte(text), mode); err != nil {
			t.Fatal(err)
		}
	}
	t.Chdir(root)
	root, _ = filepath.EvalSymlinks(root) // the root bench finds (macOS: /var is /private/var)
	for _, v := range []string{"BENCH_CPU", "FILTER", "LANGS", "TABLE", "ARGS_SINGLE", "ARGS_OPT", "BENCH_EXPECTED", "MAX_TIME", "HYPERFINE_OPTS"} {
		t.Setenv(v, "")
	}
	return root
}

// code runs bench with args and returns its exit status.
func code(args ...string) int {
	err := run(args)
	var ee *exitError
	switch {
	case err == nil:
		return 0
	case errors.As(err, &ee):
		return ee.code
	}
	return 1
}

func write(t *testing.T, path, text string) {
	t.Helper()
	if err := os.WriteFile(path, []byte(text), 0o644); err != nil {
		t.Fatal(err)
	}
}

func read(t *testing.T, path string) string {
	t.Helper()
	b, err := os.ReadFile(path)
	if err != nil {
		t.Fatal(err)
	}
	return string(b)
}

func TestCheck(t *testing.T) {
	root := repo(t, "demo | - | - | -\n", map[string]string{
		"algos/demo/bin/c.run":         "cat\n",
		"algos/demo/expected.txt":      "ok\r\n",
		"algos/demo/input.txt":         "ok\r\n",
		"algos/numeric/bin/c.run":      "echo\n",
		"algos/numeric/args.txt":       "1\n",
		"numeric-expected":             "10 20\n",
		"algos/demo/bin/input-200.txt": "timed\n",
		"oracle":                       "timed\n",
	})
	demo := filepath.Join(root, "algos/demo")
	if c := code("check", "demo"); c != 0 {
		t.Errorf("check: %d", c)
	}
	write(t, demo+"/input.txt", "ok\n")
	if c := code("check", "demo"); c != 1 {
		t.Errorf("CRLF mismatch: %d, want 1", c)
	}
	write(t, demo+"/input.txt", "ok\r\n")
	t.Setenv("FILTER", "^rust$")
	if c := code("check", "demo"); c != 2 {
		t.Errorf("empty selection: %d, want 2", c)
	}
	t.Setenv("FILTER", "")
	os.Remove(demo + "/expected.txt")
	write(t, demo+"/expected.bin", "\x00\xff\r\n")
	write(t, demo+"/input.txt", "\x00\xff\r\n")
	if c := code("check", "demo"); c != 0 {
		t.Errorf("binary output: %d", c)
	}
	// check-size reads the fasta input of the size, not input.txt.
	if c := code("check-size", "demo", "200", root+"/oracle"); c != 0 {
		t.Errorf("check-size: %d", c)
	}
	if c := code("check-size", "demo", "200", demo+"/expected.bin"); c != 1 {
		t.Errorf("check-size, other output: %d, want 1", c)
	}
	if c := code("check-size", "demo", "200", root+"/no-such-oracle"); c != 2 {
		t.Errorf("check-size, no oracle: %d, want 2", c)
	}
	// Nor args.txt for an algorithm of arguments.
	if c := code("check-size", "numeric", "10|20", root+"/numeric-expected"); c != 0 {
		t.Errorf("check-size, arguments: %d", c)
	}
}

// hyperfine stands for hyperfine: it writes "partial" into its exports and exits MOCK_STATUS
// (its arguments appended to the file MOCK_ARGS, when set).
const hyperfine = `#!/bin/sh
[ -n "$MOCK_ARGS" ] && echo "$@" >>"$MOCK_ARGS"
while [ $# -gt 0 ]; do
  case $1 in --export-json|--export-markdown) echo partial >"$2"; shift;; esac
  shift
done
exit "${MOCK_STATUS:-42}"
`

func TestBench(t *testing.T) {
	root := repo(t, "demo | 100 | 10 | go\n", map[string]string{
		"algos/demo/bin/rust.run":         "true\n",
		"algos/demo/bin/go.run":           "true\n",
		"algos/demo/bin/rust-eco.run":     "true\n",
		"algos/demo/bin/c-eco-single.run": "true\n",
		"mocks/hyperfine":                 hyperfine,
	})
	t.Setenv("PATH", root+"/mocks:"+os.Getenv("PATH"))
	bin := filepath.Join(root, "algos/demo/bin")
	exts := []string{"size", "slow", "model", "json", "md", "env", "stdout-sha256"}
	for _, ext := range exts {
		write(t, bin+"/results-multi."+ext, "archived\n")
	}
	// A failed measurement keeps the results of the last one, and stops.
	if c := code("bench", "demo"); c != 42 {
		t.Errorf("hyperfine failed: %d, want 42", c)
	}
	for _, ext := range exts {
		if read(t, bin+"/results-multi."+ext) != "archived\n" {
			t.Errorf("results-multi.%s overwritten", ext)
		}
	}
	if m, _ := filepath.Glob(bin + "/results-single.*"); m != nil {
		t.Errorf("single table measured after a failure: %v", m)
	}
	t.Setenv("MOCK_STATUS", "0")
	if c := code("bench", "demo"); c != 0 {
		t.Fatalf("bench: %d", c)
	}
	for _, f := range []string{"multi.md", "multi.json", "single.md", "single.json", "eco-multi.json", "eco-single.json"} {
		if read(t, bin+"/results-"+f) != "partial\n" {
			t.Errorf("results-%s not written", f)
		}
	}
	if read(t, bin+"/results-multi.size") != "args: 100\n" || read(t, bin+"/results-single.size") != "args: 10\n" ||
		read(t, bin+"/results-eco-multi.size") != "args: 100\n" || read(t, bin+"/results-eco-single.size") != "args: 10\n" {
		t.Error("sizes")
	}
	if !strings.Contains(read(t, bin+"/results-multi.env"), "TENOR_VT_STACK_RESERVE=512K\n") {
		t.Error("run environment")
	}
	// No program selected, or every one failed: nothing measured, nothing written.
	write(t, bin+"/rust.run", "false\n")
	t.Setenv("TABLE", "multi")
	for _, filter := range []string{"^absent$", "^rust$"} {
		t.Setenv("FILTER", filter)
		if c := code("bench", "demo"); c != 2 {
			t.Errorf("FILTER=%s: %d, want 2", filter, c)
		}
	}
	// BENCH_EXPECTED is the output of the size measured (30), not of args.txt.
	write(t, bin+"/rust.run", "echo\n")
	write(t, root+"/algos/demo/args.txt", "4\n")
	write(t, root+"/algos/demo/expected.txt", "4\n")
	write(t, root+"/timed.expected", "30\n")
	t.Setenv("BENCH_EXPECTED", root+"/algos/demo/expected.txt")
	if c := code("bench", "demo", "30"); c != 2 {
		t.Errorf("other output: %d, want 2", c)
	}
	if read(t, bin+"/results-multi.size") != "args: 100\n" {
		t.Error("results of a failed bench written")
	}
	t.Setenv("BENCH_EXPECTED", root+"/timed.expected")
	if c := code("bench", "demo", "30"); c != 0 {
		t.Fatalf("expected output: %d", c)
	}
	sum := sha256.Sum256([]byte("30\n"))
	if read(t, bin+"/results-multi.size") != "args: 30\n" || read(t, bin+"/results-multi.stdout-sha256") != hex.EncodeToString(sum[:])+"\n" {
		t.Error("results of the verified run")
	}
	// A run without a reference output does not keep the one of an earlier run.
	t.Setenv("BENCH_EXPECTED", "")
	if c := code("bench", "demo", "30"); c != 0 || read(t, bin+"/results-multi.stdout-sha256") != "" {
		t.Errorf("unverified run: %d, %q", c, read(t, bin+"/results-multi.stdout-sha256"))
	}
	// SMOKE: one run without warmup, into the usual results.
	t.Setenv("SMOKE", "1")
	t.Setenv("MOCK_ARGS", root+"/hyperfine-args")
	if c := code("bench", "demo", "31"); c != 0 {
		t.Fatalf("smoke: %d", c)
	}
	if args := read(t, root+"/hyperfine-args"); !strings.Contains(args, "--warmup 0 ") || !strings.Contains(args, "--runs 1 ") {
		t.Errorf("smoke hyperfine arguments: %s", args)
	}
	if read(t, bin+"/results-multi.size") != "args: 31\n" {
		t.Error("smoke results not in the usual files")
	}
	// The same table again: up to date, hyperfine is not run; FORCE measures it anyway.
	os.Remove(root + "/hyperfine-args")
	if c := code("bench", "demo", "31"); c != 0 {
		t.Fatalf("up to date: %d", c)
	}
	if _, err := os.Stat(root + "/hyperfine-args"); err == nil {
		t.Error("up-to-date table measured again")
	}
	t.Setenv("FORCE", "1")
	if c := code("bench", "demo", "31"); c != 0 {
		t.Fatalf("force: %d", c)
	}
	if _, err := os.Stat(root + "/hyperfine-args"); err != nil {
		t.Error("FORCE did not measure the table")
	}
	t.Setenv("FORCE", "")
	// Another setting (SMOKE off: 5 runs) measures it again.
	os.Remove(root + "/hyperfine-args")
	t.Setenv("SMOKE", "")
	if c := code("bench", "demo", "31"); c != 0 {
		t.Fatalf("settings changed: %d", c)
	}
	if _, err := os.Stat(root + "/hyperfine-args"); err != nil {
		t.Error("table not measured again after a change of settings")
	} else if !strings.Contains(read(t, root+"/hyperfine-args"), "--warmup 1 ") {
		t.Error("no warmup run outside SMOKE")
	}
}

func TestCalibrate(t *testing.T) {
	sizes := "pidigits | 3000 | - | all\nbinarytrees | 19 | 17 | zig-1\nnbody | - | 100000 |\n"
	root := repo(t, sizes, map[string]string{
		"algos/pidigits/bin/rust-4.run":       "false\n",
		"algos/binarytrees/bin/rust-5.run":    "true\n",
		"algos/binarytrees/bin/zig-1.run":     "false\n",
		"mocks/pidigits":                      "#!/bin/sh\n[ \"$1\" -le 1000 ]\n",
		"algos/nbody/bin/rust-eco-single.run": "./mocks/nbody\n",
		"mocks/nbody":                         "#!/bin/sh\n[ \"$1\" -le 250000 ]\n",
	})
	// A table without any program that runs: the sizes are kept.
	for _, algo := range []string{"pidigits", "binarytrees"} {
		if c := code("calibrate", algo); c != 2 {
			t.Errorf("%s: %d, want 2", algo, c)
		}
		if read(t, root+"/bench-sizes.txt") != sizes {
			t.Errorf("%s: sizes changed", algo)
		}
	}
	// Fast runs on the first two sizes of the ladder only: the larger one is kept.
	write(t, root+"/algos/pidigits/bin/rust-4.run", root+"/mocks/pidigits\n")
	if c := code("calibrate", "pidigits"); c != 0 {
		t.Fatalf("calibrate: %d", c)
	}
	if !regexp.MustCompile(`(?m)^pidigits +\| 1000 +\| - +\| all +\| -$`).MatchString(read(t, root+"/bench-sizes.txt")) {
		t.Errorf("sizes:\n%s", read(t, root+"/bench-sizes.txt"))
	}
	// Without a single program, the single size is calibrated on the eco-single ones.
	if c := code("calibrate", "nbody"); c != 0 {
		t.Fatalf("calibrate nbody: %d", c)
	}
	if !regexp.MustCompile(`(?m)^nbody +\| - +\| 250000 +\| +\| -$`).MatchString(read(t, root+"/bench-sizes.txt")) {
		t.Errorf("eco-single sizes:\n%s", read(t, root+"/bench-sizes.txt"))
	}
}

func TestBuild(t *testing.T) {
	root := repo(t, "demo | - | - | -\n", map[string]string{
		"algos/demo/single/go/main.go": "package main\n\nfunc main() { println(1) }\n",
		"algos/demo/multi/go-2/a.go":   "",
		"algos/demo/multi/go-2/b.go":   "",
	})
	t.Setenv("LANGS", "go")
	if c := code("build", "demo", "nothing"); c != 1 {
		t.Errorf("build: %d, want 1 (go-2 has two sources, nothing is no algorithm)", c)
	}
	run := read(t, root+"/algos/demo/bin/go-single.run")
	if want := root + "/algos/demo/bin/go-single\n"; run != want {
		t.Errorf("%q, want %q", run, want)
	}
	if _, err := os.Stat(root + "/algos/demo/bin/go-2.run"); err == nil {
		t.Error("go-2 built")
	}
	// Built again only when out of date: same files, nothing to do; a changed source, a new build.
	exe := root + "/algos/demo/bin/go-single"
	stamp := func() time.Time {
		fi, err := os.Stat(exe)
		if err != nil {
			t.Fatal(err)
		}
		return fi.ModTime()
	}
	before := stamp()
	time.Sleep(10 * time.Millisecond)
	code("build", "demo")
	if !stamp().Equal(before) {
		t.Error("up-to-date program built again")
	}
	write(t, root+"/algos/demo/single/go/main.go", "package main\n\nfunc main() { println(2) }\n")
	code("build", "demo")
	if stamp().Equal(before) {
		t.Error("changed program not built again")
	}
	before = stamp()
	t.Setenv("FORCE", "1")
	code("build", "demo")
	if stamp().Equal(before) {
		t.Error("FORCE did not build again")
	}
}
