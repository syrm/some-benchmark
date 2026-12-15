// Package build compiles the programs of an algorithm into ALGO/bin/, one language at a time.
//
// Each program built comes with ALGO/bin/LABEL.run, the command line that starts it (without
// arguments), and ALGO/bin/LABEL.cmd, the command that built it (for the report, paths relative to
// the root). The output of a build goes to ALGO/bin/LABEL.log.
package build

import (
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"

	"somebenchmark/bench/internal/proc"
	"somebenchmark/bench/internal/suite"
	"somebenchmark/bench/internal/ui"
)

// Languages are the languages, in the order they are built.
var Languages = []string{"tenor", "c", "rust", "go", "zig", "nim", "csharp", "java"}

var builders = map[string]func(*Builder){
	"tenor": (*Builder).tenor, "c": (*Builder).c, "rust": (*Builder).rust, "go": (*Builder).goLang,
	"zig": (*Builder).zig, "nim": (*Builder).nim, "csharp": (*Builder).csharp, "java": (*Builder).java,
}

// Builder compiles the programs of one algorithm.
type Builder struct {
	Root     string
	Algo     *suite.Algo
	Sel      suite.Selection
	TenorC   string   // the Tenor compiler (TENORC)
	JavaOpts []string // options of the java command line (JAVA_OPTS)
	Failed   []string // ALGO/LABEL of each program that did not build
	// Toolchains are the version lines of the toolchains (bench versions), by language: a new
	// version builds the programs of its language again.
	Toolchains map[string]string
	Force      bool              // FORCE: build every program, even up to date
	fps        map[string]string // fingerprint of each program being built (LABEL.fp)
}

// Build compiles the programs of the selected languages.
func (b *Builder) Build() {
	for _, lang := range Languages {
		if b.Sel.Lang(lang) {
			builders[lang](b)
		}
	}
}

func (b *Builder) fail(label, why string) {
	ui.Fail(label, why)
	b.Failed = append(b.Failed, b.Algo.Name+"/"+label)
}

func (b *Builder) rel(path string) string { return strings.TrimPrefix(path, b.Root+"/") }

func (b *Builder) bin(name string) string { return filepath.Join(b.Algo.Bin, name) }

// source returns the source of a one-file program: the only *.ext of its directory, or fails it.
func (b *Builder) source(p suite.Program, ext string) (string, bool) {
	files, _ := filepath.Glob(filepath.Join(p.Dir, "*."+ext))
	if len(files) != 1 {
		b.fail(p.Label, "expected one ."+ext+" file in "+b.rel(p.Dir))
		return "", false
	}
	return files[0], true
}

// logged runs one build step with its output in LABEL.log; on success it writes LABEL.cmd (a
// failed build keeps the binary of an earlier one), on failure it reports it.
func (b *Builder) logged(label string, argv ...string) bool {
	return b.steps(label, "", nil, argv)
}

// steps runs build steps in dir (empty: the working directory) with env added, all with their
// output in LABEL.log; it writes LABEL.cmd of the last one when every step succeeds.
func (b *Builder) steps(label, dir string, env []string, steps ...[]string) bool {
	log := b.bin(label + ".log")
	f, err := os.Create(log)
	if err != nil {
		b.fail(label, err.Error())
		return false
	}
	defer f.Close()
	for _, argv := range steps {
		cmd := exec.Command(argv[0], argv[1:]...)
		cmd.Dir, cmd.Stdout, cmd.Stderr = dir, f, f
		if env != nil {
			cmd.Env = append(os.Environ(), env...)
		}
		if err := cmd.Run(); err != nil {
			f.WriteString(err.Error() + "\n")
			b.failure(label, log)
			return false
		}
	}
	b.writeCmd(label, steps[len(steps)-1])
	return true
}

var windowsOnly = regexp.MustCompile(`windows\.h.*(No such file|not found)`)

// failure reports a failed build with the end of its log. A source written against the Win32 API
// (fibers, timers) cannot build here: it is skipped, not failed.
func (b *Builder) failure(label, log string) {
	text, _ := os.ReadFile(log)
	if windowsOnly.Match(text) {
		ui.Skip(label, "Windows only (Win32 API)")
		return
	}
	b.fail(label, "build failed (see "+b.rel(log)+")")
	lines := strings.Split(strings.TrimRight(string(text), "\n"), "\n")
	for _, l := range lines[max(0, len(lines)-8):] {
		ui.Log("      %s", l)
	}
}

// writeCmd writes LABEL.cmd: the command, paths relative to the root; sh -c SCRIPT is the script.
func (b *Builder) writeCmd(label string, argv []string) {
	text := proc.Quote(argv)
	if len(argv) == 3 && argv[0] == "sh" && argv[1] == "-c" {
		text = argv[2]
	}
	os.WriteFile(b.bin(label+".cmd"), []byte(strings.ReplaceAll(text, b.Root+"/", "")+"\n"), 0o644)
}

// writeRun writes LABEL.run, and LABEL.fp: the program is built, up to date until what it is built
// from changes (see Fingerprint).
func (b *Builder) writeRun(label string, argv ...string) {
	os.WriteFile(b.bin(label+".run"), []byte(strings.Join(argv, " ")+"\n"), 0o644)
	if fp, ok := b.fps[label]; ok {
		os.WriteFile(b.bin(label+".fp"), []byte(fp+"\n"), 0o644)
	}
}

// lines returns the non-empty lines of a build file, trimmed; none when it does not exist.
func lines(path string) []string {
	text, _ := os.ReadFile(path)
	var out []string
	for l := range strings.Lines(string(text)) {
		if l = strings.TrimSpace(l); l != "" {
			out = append(out, l)
		}
	}
	return out
}

func exists(path string) bool {
	_, err := os.Stat(path)
	return err == nil
}
