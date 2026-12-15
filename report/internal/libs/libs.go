// Package libs gives the note (the † of report.html) of the programs that use a library outside
// the standard library of their language, found in the files that build them, so that none can be
// forgotten:
//   - C: the -l of its build file, the .c files it compiles from include/, a header copied next
//     to its source (khash.h), the POSIX regex of the C library (#include <regex.h>);
//   - Zig: its libs file, the POSIX regex of the C library (extern fn regcomp);
//   - Rust: the [dependencies] of its Cargo.toml;
//   - Go: the -l of its #cgo LDFLAGS, and imports outside the standard library (a dot in the path);
//   - Java: its maven file, and java.lang.foreign lookups of "libX";
//   - C#: the "libX" of its DllImport;
//   - Nim: its passL -l and the <X.h> headers of its importc.
//
// Tenor is not scanned: its programs import only their standard library. A library
// missing from Libs is an error: add it there, with what the standard library lacks.
package libs

import (
	"fmt"
	"os"
	"path/filepath"
	"regexp"
	"slices"
	"sort"
	"strings"
)

// LangNames are the names of the languages shown in the notes.
var LangNames = map[string]string{"c": "C", "zig": "Zig", "rust": "Rust", "go": "Go", "java": "Java",
	"csharp": "C#", "nim": "Nim", "tenor": "Tenor"}

// Lib describes a library: what the standard library lacks, the text of the note, and whether it
// is written in C (other languages then say how they call it).
type Lib struct {
	Gap  string
	Text string
	InC  bool
}

// Libs maps each known library to its description; nil marks a companion of another library of
// the program, without a note of its own.
var Libs = map[string]*Lib{
	"gmp":        {"de grands entiers", "GMP (bibliothèque C tierce)", true},
	"num-bigint": {"de grands entiers", "crate num-bigint (bibliothèque tierce)", false},
	"num-traits": nil,
	"yyjson":     {"de JSON", "yyjson (bibliothèque tierce)", false},
	"serde_json": {"de JSON", "serde_json (bibliothèque tierce)", false},
	"jackson":    {"de JSON", "Jackson (bibliothèque tierce)", false},
	"regex-libc": {"d'expressions régulières", "regex POSIX de la libc (glibc)", true},
	"regex":      {"d'expressions régulières", "crate regex (bibliothèque tierce)", false},
	"khash":      {"de table de hachage", "khash de klib (bibliothèque C tierce de référence, en-tête copié à côté du programme)", false},
	"zstd":       {"de zstd", "libzstd (bibliothèque C de référence)", true},
	"zstd-sys":   {"de zstd", "libzstd (bibliothèque C de référence), appelée par crate zstd-sys", false},
	"uv":         {"de tâches légères", "boucle d'événements libuv (bibliothèque C tierce de référence), un thread", true},
	"tokio":      {"de tâches légères", "runtime tokio (bibliothèque tierce)", false},
}

// cCall says how each language calls a library written in C (added to the note).
var cCall = map[string]string{"zig": "lien direct", "go": "cgo", "java": "java.lang.foreign",
	"csharp": "P/Invoke", "nim": "importc"}

// gaps replace "pas <gap> dans la bibliothèque standard" when the standard library says more.
var gaps = map[[2]string]string{
	{"zig", "de tâches légères"}: "pas de tâches légères utilisables dans la bibliothèque standard (std.Io.Evented ne compile pas en 0.17.1)",
}

// system lists the libraries every program may link (the C library and the system's) and the
// headers of the C library.
var system = map[string]bool{"m": true, "pthread": true, "omp": true, "c": true, "dl": true, "rt": true,
	"stdlib": true, "stdio": true, "string": true, "stdint": true, "math": true, "time": true, "unistd": true}

var (
	reLink      = regexp.MustCompile(`(?:^|\s)-l(\w[\w.+-]*)`)
	reIncludeC  = regexp.MustCompile(`include/(\w+)\.c\b`)
	reRegexH    = regexp.MustCompile(`#include\s*<regex\.h>`)
	reRegcomp   = regexp.MustCompile(`extern fn regcomp\b`)
	reDeps      = regexp.MustCompile(`(?ms)^\[dependencies\]\n(.*?)(?:^\[|\z)`)
	reDepName   = regexp.MustCompile(`(?m)^([\w-]+)\s*=`)
	reCgo       = regexp.MustCompile(`#cgo\b[^:\n]*LDFLAGS:(.*)`)
	reGoImport  = regexp.MustCompile(`(?m)^\s*(?:import\s+)?(?:\w+\s+)?"(\w[\w-]*\.[\w.-]+/[^"]*)"`)
	reJavaLib   = regexp.MustCompile(`libraryLookup\("lib(\w+)`)
	reDllImport = regexp.MustCompile(`\[(DllImport|LibraryImport)\b`)
	reQuotedLib = regexp.MustCompile(`"lib(\w+)"`)
	rePassL     = regexp.MustCompile(`passL:\s*"([^"]*)"`)
	reHeader    = regexp.MustCompile(`"<(\w+)\.h>"`)
)

func read(path string) string {
	b, err := os.ReadFile(path)
	if err != nil {
		return ""
	}
	return string(b)
}

// sources concatenates the files of d with one of the extensions, in name order.
func sources(d string, exts ...string) string {
	entries, err := os.ReadDir(d)
	if err != nil {
		return ""
	}
	var b strings.Builder
	for _, e := range entries {
		if !e.IsDir() && slices.Contains(exts, filepath.Ext(e.Name())) {
			b.WriteString(read(filepath.Join(d, e.Name())))
		}
	}
	return b.String()
}

func groups(re *regexp.Regexp, s string) []string {
	var out []string
	for _, m := range re.FindAllStringSubmatch(s, -1) {
		out = append(out, m[1])
	}
	return out
}

// Found returns the libraries the program of directory d uses, as keys of Libs (or unknown names),
// in the order they are found.
func Found(d, lang string) []string {
	var out []string
	switch lang {
	case "c":
		build := read(filepath.Join(d, "build"))
		out = append(out, groups(reLink, build)...)
		out = append(out, groups(reIncludeC, build)...)
		headers, _ := filepath.Glob(filepath.Join(d, "*.h"))
		sort.Strings(headers)
		for _, h := range headers {
			out = append(out, strings.TrimSuffix(filepath.Base(h), ".h"))
		}
		if reRegexH.MatchString(sources(d, ".c")) {
			out = append(out, "regex-libc")
		}
	case "zig":
		out = append(out, strings.Fields(read(filepath.Join(d, "libs")))...)
		if reRegcomp.MatchString(sources(d, ".zig")) {
			out = append(out, "regex-libc")
		}
	case "rust":
		if m := reDeps.FindStringSubmatch(read(filepath.Join(d, "Cargo.toml"))); m != nil {
			out = append(out, groups(reDepName, m[1])...)
		}
	case "go":
		code := sources(d, ".go")
		for _, flags := range groups(reCgo, code) {
			out = append(out, groups(reLink, flags)...)
		}
		out = append(out, groups(reGoImport, code)...)
	case "java":
		for a := range strings.FieldsSeq(read(filepath.Join(d, "maven"))) {
			if strings.Contains(a, "jackson") {
				a = "jackson"
			}
			out = append(out, a)
		}
		out = append(out, groups(reJavaLib, sources(d, ".java"))...)
	case "csharp":
		if code := sources(d, ".cs"); reDllImport.MatchString(code) {
			out = append(out, groups(reQuotedLib, code)...)
		}
	case "nim":
		code := sources(d, ".nim")
		for _, flags := range groups(rePassL, code) {
			out = append(out, groups(reLink, flags)...)
		}
		if strings.Contains(code, "importc") {
			out = append(out, groups(reHeader, code)...)
		}
	}
	var seen []string
	for _, lib := range out {
		if !system[lib] && !slices.Contains(seen, lib) {
			seen = append(seen, lib)
		}
	}
	return seen
}

// Note returns the note of the program of directory d, or "" if it uses only its standard library.
// A library missing from Libs is an error.
func Note(d, lang string) (string, error) {
	found := Found(d, lang)
	var unknown []string
	for _, lib := range found {
		if _, ok := Libs[lib]; !ok {
			unknown = append(unknown, lib)
		}
	}
	if len(unknown) > 0 {
		return "", fmt.Errorf("%s: library not in libs.Libs (report/internal/libs): %s", d, strings.Join(unknown, ", "))
	}
	var parts []string
	for _, name := range found {
		lib := Libs[name]
		if lib == nil {
			continue
		}
		text := lib.Text
		if call, ok := cCall[lang]; ok && lib.InC {
			text += ", appelée par " + call
		}
		gap, ok := gaps[[2]string{lang, lib.Gap}]
		if !ok {
			gap = "pas " + lib.Gap + " dans la bibliothèque standard"
		}
		parts = append(parts, gap+" : "+text)
	}
	if len(parts) == 0 {
		return "", nil
	}
	name := LangNames[lang]
	if name == "" {
		name = lang
	}
	return name + " : " + strings.Join(parts, " ; "), nil
}

// ProgramDir returns the directory of a program: ALGO/single/LANG, ALGO/opt/LANG or ALGO/multi/LABEL.
func ProgramDir(algos, algo, table, label, lang string) string {
	if table == "multi" {
		return filepath.Join(algos, algo, "multi", label)
	}
	return filepath.Join(algos, algo, table, lang)
}

// Program is a program of the benchmarks and the libraries outside its standard library.
type Program struct {
	Algo, Table, Label, Lang string
	Libs                     []string // keys of Libs, companions included
	Note                     string
}

// Programs lists every program of algos (ALGO/single/LANG, ALGO/multi/LABEL, ALGO/opt/LANG), by
// algorithm, table and label, with its libraries. A library missing from Libs is an error.
func Programs(algos string) ([]Program, error) {
	dirs, err := filepath.Glob(filepath.Join(algos, "*", "*", "*"))
	if err != nil {
		return nil, err
	}
	var out []Program
	for _, d := range dirs {
		table := filepath.Base(filepath.Dir(d))
		if fi, err := os.Stat(d); err != nil || !fi.IsDir() || (table != "single" && table != "multi" && table != "opt") {
			continue
		}
		name := filepath.Base(d)
		lang, _, _ := strings.Cut(name, "-")
		label := name
		if table != "multi" {
			label = lang + "-" + table
		}
		note, err := Note(d, lang)
		if err != nil {
			return nil, err
		}
		out = append(out, Program{Algo: filepath.Base(filepath.Dir(filepath.Dir(d))), Table: table, Label: label,
			Lang: lang, Libs: Found(d, lang), Note: note})
	}
	order := map[string]int{"single": 0, "multi": 1, "opt": 2}
	sort.SliceStable(out, func(i, j int) bool {
		a, b := out[i], out[j]
		if a.Algo != b.Algo {
			return a.Algo < b.Algo
		}
		if a.Table != b.Table {
			return order[a.Table] < order[b.Table]
		}
		return a.Label < b.Label
	})
	return out, nil
}
