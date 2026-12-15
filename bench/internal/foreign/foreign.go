// Package foreign measures the share of the CPU time of a program spent in libraries not written
// in its language (make foreign, bench foreign), from a perf profile.
//
// The samples of `perf record` (all threads and child processes) are attributed by the code they
// hit (self time: a library that calls back into the program does not get the time of the call):
//   - lang: the program and the runtime of its language (JVM and its JIT code, CLR,
//     Go runtime...), counted as the language;
//   - foreign: a library written in another language, dynamic (libc, libgmp, libzstd...) or linked
//     statically into the program (recognized by its symbols: ZSTD_*, __gmpz_*, pcre2_*, mi_*...);
//   - kernel: system calls, page faults and the launchers of the harness (timeout, taskset, mise):
//     neither the language nor a library;
//   - unknown: user code that perf cannot name (no symbol): shown apart, as a margin of error. In a
//     program without symbols (stripped), the unnamed code counts as the language when the binary
//     holds none of the fingerprints of the C libraries above (their error messages).
//
// foreign is a percentage of all the samples. The C libraries are not foreign to a C program, and
// the allocator of the libc (malloc, free...) is foreign to no program: it is the default memory
// management of most languages.
package foreign

import (
	"bufio"
	"bytes"
	"crypto/sha256"
	_ "embed"
	"encoding/hex"
	"encoding/json"
	"fmt"
	"io"
	"maps"
	"math"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"sort"
	"strconv"
	"strings"
)

// runtimes are the dso name prefixes counted as their language (JIT code has its own names).
var runtimes = map[string][]string{
	"java": {"libjvm", "libjava", "libjimage", "libnio", "libnet", "libverify", "libmanagement",
		"libjsvml", "[JIT]", "perf-", "jitted-"},
	"csharp": {"libcoreclr", "libclrjit", "libSystem.", "libhostfxr", "libhostpolicy", "dotnet",
		"memfd:doublemapper", "perf-", "jitted-"},
}

// jit lists the languages whose JIT code perf sees as [unknown] user code.
var jit = map[string]bool{"java": true, "csharp": true}

// staticForeign recognizes the symbols of C libraries linked statically into programs of other
// languages.
var staticForeign = []struct {
	lib     string
	pattern *regexp.Regexp
}{
	{"libzstd", regexp.MustCompile(`^(ZSTD|ZSTDMT|HUF|FSE|HIST|POOL|ZDICT|COVER|ERR)_`)},
	{"libgmp", regexp.MustCompile(`^(__gmp|__mpn|__mpz|__mpq|mpn_|mpz_)`)},
	{"mpfr", regexp.MustCompile(`^mpfr_`)},
	{"pcre2", regexp.MustCompile(`^_?pcre2_`)},
	{"mimalloc", regexp.MustCompile(`^_?mi_`)},
}

// fingerprints is text that a C library linked statically leaves in a binary, found even without
// symbols.
var fingerprints = [][]byte{
	[]byte("Corrupted block detected"), []byte("Restored data doesn"), []byte("Frame requires too much memory"), // libzstd
	[]byte("gmp: overflow in mpz type"), []byte("GNU MP: Cannot allocate memory"), // libgmp
	[]byte("PCRE2"), []byte("pcre2_"), // pcre2
	[]byte("mimalloc"),
}

// harness lists the launchers of the harness, counted with the kernel.
var harness = map[string]bool{"timeout": true, "taskset": true, "mise": true}

// libcAlloc matches the allocator of the libc (malloc, free... and their glibc internals): counted
// as the language, for every language. It is the default memory management of C, Rust (Box), Zig
// (c_allocator), Nim..., so a program is not marked foreign for allocating; the other functions of
// the libc stay foreign.
var libcAlloc = regexp.MustCompile(
	`^(__libc_)?(malloc|free|cfree|realloc|calloc|memalign|aligned_alloc|posix_memalign|valloc|pvalloc|` +
		`malloc_usable_size|reallocarray)\d*$` +
		`|^(_int_|_mid_memalign|sysmalloc|systrim|mtrim|malloc_|tcache|unlink_chunk|arena_|__malloc_|` +
		`alloc_perturb|_dl_early_allocate|__default_morecore|__glibc_morecore|ptmalloc_)`)

var symSuffix = regexp.MustCompile(`^__GI_|@.*$|\.(isra|part|constprop|cold)[.\d]*$`)

// cxx are the C++ libraries (foreign to C as well).
var cxx = []string{"libstdc++", "libc++"}

var line = regexp.MustCompile(`^\s*([\d.]+)%\s+(.*?)\s+\[([.kgu])\]\s+(.*)$`)
var soVersion = regexp.MustCompile(`\.so(\.[\d.]+)?$`)

// LibName gives the library of a dso: libzstd.so.1.6.0 -> libzstd.
func LibName(dso string) string {
	if strings.HasPrefix(dso, "[JIT]") {
		return "PCRE (code JIT)" // machine code that PCRE compiles the regexes into (STUDY_JIT_COMPILE)
	}
	base := dso[strings.LastIndex(dso, "/")+1:]
	base, _, _ = strings.Cut(base, " ")
	return soVersion.ReplaceAllString(base, "")
}

func hasPrefix(s string, prefixes []string) bool {
	for _, p := range prefixes {
		if strings.HasPrefix(s, p) {
			return true
		}
	}
	return false
}

// Classify returns the kind (lang, foreign, kernel or unknown) and the library of one sample group.
func Classify(lang, exe, dso, mode, sym string, clean bool) (string, string) {
	if mode == "k" || dso == "[kernel.kallsyms]" || dso == "[vdso]" || dso == "[vsyscall]" || harness[dso] {
		return "kernel", ""
	}
	if dso == "[unknown]" {
		if jit[lang] {
			return "lang", ""
		}
		return "unknown", ""
	}
	base := dso[strings.LastIndex(dso, "/")+1:]
	if hasPrefix(base, runtimes[lang]) || (lang == "csharp" && strings.HasSuffix(base, ".dll")) {
		return "lang", ""
	}
	if base == exe || strings.HasPrefix(base, exe+" ") {
		for _, s := range staticForeign {
			if lang != "c" && s.pattern.MatchString(sym) {
				return "foreign", s.lib
			}
		}
		if strings.HasPrefix(sym, "0x") && !clean {
			return "unknown", ""
		}
		return "lang", ""
	}
	if lang == "c" && !hasPrefix(base, cxx) {
		return "lang", "" // C libraries (libc, libgmp, libpcre2...) are C
	}
	if LibName(dso) == "libc" && libcAlloc.MatchString(symSuffix.ReplaceAllString(sym, "")) {
		return "lang", "" // the system allocator is the default memory management of the program
	}
	return "foreign", LibName(dso)
}

// Share is the share of one library, in percent.
type Share struct {
	Lib string
	Pct float64
}

// Libs are the shares of the libraries, by decreasing share; JSON keeps their order.
type Libs []Share

// MarshalJSON writes the libraries as one object, in order.
func (l Libs) MarshalJSON() ([]byte, error) {
	var b bytes.Buffer
	b.WriteByte('{')
	for i, s := range l {
		if i > 0 {
			b.WriteByte(',')
		}
		k, _ := json.Marshal(s.Lib)
		b.Write(k)
		b.WriteByte(':')
		b.WriteString(strconv.FormatFloat(s.Pct, 'f', -1, 64))
	}
	b.WriteByte('}')
	return b.Bytes(), nil
}

// UnmarshalJSON reads an object of libraries, keeping its order.
func (l *Libs) UnmarshalJSON(data []byte) error {
	d := json.NewDecoder(bytes.NewReader(data))
	if t, err := d.Token(); err != nil || t != json.Delim('{') {
		return fmt.Errorf("libs: object expected")
	}
	*l = nil
	for d.More() {
		t, err := d.Token()
		if err != nil {
			return err
		}
		var pct float64
		if err := d.Decode(&pct); err != nil {
			return err
		}
		*l = append(*l, Share{t.(string), pct})
	}
	return nil
}

// Result is the profile of one program.
type Result struct {
	Lang     float64 `json:"lang"`
	Foreign  float64 `json:"foreign"`
	Kernel   float64 `json:"kernel"`
	Unknown  float64 `json:"unknown"`
	Stripped bool    `json:"stripped"`
	Libs     Libs    `json:"libs"`
}

func round1(v float64) float64 { return math.RoundToEven(v*10) / 10 }

// Analyze classifies the lines of `perf report --stdio -q --no-children --sort dso,sym` of a
// program of language lang whose executable is named exe.
func Analyze(report, lang, exe string, clean bool) Result {
	shares := map[string]float64{}
	libs := map[string]float64{}
	for l := range strings.Lines(report) {
		m := line.FindStringSubmatch(strings.TrimRight(l, "\n"))
		if m == nil {
			continue
		}
		pct, _ := strconv.ParseFloat(m[1], 64)
		kind, lib := Classify(lang, exe, strings.TrimSpace(m[2]), m[3], strings.TrimSpace(m[4]), clean)
		shares[kind] += pct
		if lib != "" {
			libs[lib] += pct
		}
	}
	r := Result{Lang: round1(shares["lang"]), Foreign: round1(shares["foreign"]), Kernel: round1(shares["kernel"]),
		Unknown: round1(shares["unknown"]), Stripped: clean, Libs: Libs{}}
	for lib, pct := range libs {
		if round1(pct) >= 0.1 {
			r.Libs = append(r.Libs, Share{lib, round1(pct)})
		}
	}
	sort.SliceStable(r.Libs, func(i, j int) bool {
		if r.Libs[i].Pct != r.Libs[j].Pct {
			return r.Libs[i].Pct > r.Libs[j].Pct
		}
		return r.Libs[i].Lib < r.Libs[j].Lib
	})
	return r
}

// strippedClean is true when the program at path has no symbols and none of the fingerprints.
func strippedClean(path string) bool {
	var stderr bytes.Buffer
	cmd := exec.Command("nm", path)
	cmd.Stderr = &stderr
	if cmd.Run(); !strings.Contains(stderr.String(), "no symbols") {
		return false
	}
	data, err := os.ReadFile(path)
	if err != nil {
		return false
	}
	for _, f := range fingerprints {
		if bytes.Contains(data, f) {
			return false
		}
	}
	return true
}

// Profile prints {label: result} for the perf data of one program as one JSON line.
func Profile(w io.Writer, label, data, path string) error {
	clean := strippedClean(path)
	out, err := exec.Command("perf", "report", "-i", data, "--stdio", "-q", "--no-children",
		"--sort", "dso,sym", "--percent-limit", "0").Output()
	if err != nil {
		return fmt.Errorf("perf report: %w", err)
	}
	lang, _, _ := strings.Cut(label, "-")
	line, err := json.Marshal(map[string]Result{label: Analyze(string(out), lang, filepath.Base(path), clean)})
	if err != nil {
		return err
	}
	_, err = fmt.Fprintf(w, "%s\n", line)
	return err
}

// Merge writes the {label: result} lines of in into the JSON file path (the programs profiled now
// replace their entry; the others are kept) and a summary to summary.
func Merge(in io.Reader, path string, summary io.Writer) error {
	var labels []string
	shares := map[string]Result{}
	sc := bufio.NewScanner(in)
	sc.Buffer(make([]byte, 1<<20), 1<<24)
	for sc.Scan() {
		if strings.TrimSpace(sc.Text()) == "" {
			continue
		}
		var m map[string]Result
		if err := json.Unmarshal(sc.Bytes(), &m); err != nil {
			return err
		}
		for k, v := range m {
			if _, ok := shares[k]; !ok {
				labels = append(labels, k)
			}
			shares[k] = v
		}
	}
	if err := sc.Err(); err != nil {
		return err
	}
	all := map[string]Result{}
	if b, err := os.ReadFile(path); err == nil {
		if json.Unmarshal(b, &all) != nil {
			all = map[string]Result{}
		}
	}
	maps.Copy(all, shares)
	b, err := json.MarshalIndent(all, "", " ")
	if err != nil {
		return err
	}
	if err := os.WriteFile(path, b, 0o644); err != nil {
		return err
	}
	sort.SliceStable(labels, func(i, j int) bool { return shares[labels[i]].Foreign > shares[labels[j]].Foreign })
	for _, label := range labels {
		v := shares[label]
		var libs []string
		for _, s := range v.Libs {
			libs = append(libs, fmt.Sprintf("%s %s %%", s.Lib, strconv.FormatFloat(s.Pct, 'f', -1, 64)))
		}
		fmt.Fprintf(summary, "  %-20s étranger %5.1f %%  inconnu %4.1f %%  noyau %4.1f %%  %s\n",
			label, v.Foreign, v.Unknown, v.Kernel, strings.Join(libs, ", "))
	}
	return nil
}

//go:embed foreign.go
var source []byte

// Rules is the SHA-256 of the classification rules (this file): a change to them profiles every
// program again.
func Rules() string {
	sum := sha256.Sum256(source)
	return hex.EncodeToString(sum[:])
}
