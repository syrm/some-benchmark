package libs

import (
	"os"
	"path/filepath"
	"strings"
	"testing"
)

// expected lists the programs ("algo table/dir") that use a library outside their standard
// library, with a word of their note. A new library or program changes it on purpose.
func expected() map[string]string {
	out := map[string]string{}
	for _, e := range []struct{ algo, langs, word string }{
		{"bignums", "c nim", "GMP"}, {"bignums", "rust", "num-bigint"},
		{"pidigits", "c nim", "GMP"}, {"pidigits", "rust", "num-bigint"},
		{"jsonparse", "c", "yyjson"}, {"jsonparse", "rust", "serde_json"}, {"jsonparse", "java", "Jackson"},
		{"jsonserialize", "c", "yyjson"}, {"jsonserialize", "rust", "serde_json"}, {"jsonserialize", "java", "Jackson"},
		{"zstd", "c zig rust go java csharp nim", "libzstd"},
	} {
		for _, lang := range strings.Fields(e.langs) {
			for _, table := range []string{"single", "opt"} {
				out[e.algo+" "+table+"/"+lang] = e.word
			}
		}
	}
	for _, table := range []string{"single", "multi", "opt"} {
		out["knucleotide "+table+"/c"] = "khash"
		out["regexredux "+table+"/c"] = "regex POSIX"
		out["regexredux "+table+"/zig"] = "regex POSIX"
		out["regexredux "+table+"/rust"] = "crate regex"
	}
	for _, algo := range []string{"threadring", "virtualthreads"} {
		out[algo+" multi/c"] = "libuv"
		out[algo+" multi/zig"] = "libuv"
		out[algo+" multi/rust"] = "tokio"
	}
	return out
}

// Every program that uses a library outside its standard library gets a note, and only those.
func TestNotesOfAllPrograms(t *testing.T) {
	programs, err := Programs("../../../algos")
	if err != nil {
		t.Fatal(err)
	}
	if len(programs) == 0 {
		t.Fatal("no programs found")
	}
	notes := map[string]string{}
	for _, p := range programs {
		dir := p.Lang
		if p.Table == "multi" {
			dir = p.Label
		}
		if p.Note != "" {
			notes[p.Algo+" "+p.Table+"/"+dir] = p.Note
		}
	}
	want := expected()
	for k, word := range want {
		if !strings.Contains(notes[k], word) {
			t.Errorf("%s: note %q, want it to contain %q", k, notes[k], word)
		}
	}
	for k := range notes {
		if _, ok := want[k]; !ok {
			t.Errorf("%s: unexpected note %q", k, notes[k])
		}
	}
	if n := notes["zstd single/go"]; !strings.HasSuffix(n, "appelée par cgo") {
		t.Errorf("zstd single/go: %q", n)
	}
	if n := notes["threadring multi/zig"]; !strings.Contains(n, "std.Io.Evented") {
		t.Errorf("threadring multi/zig: %q", n)
	}
}

// A library unknown to Libs stops the report.
func TestUnknownLibrary(t *testing.T) {
	d := t.TempDir()
	os.WriteFile(filepath.Join(d, "Cargo.toml"), []byte("[package]\nname = \"x\"\n\n[dependencies]\nrayon = \"1\"\n"), 0o644)
	if _, err := Note(d, "rust"); err == nil || !strings.Contains(err.Error(), "rayon") {
		t.Fatalf("unknown library accepted: %v", err)
	}
}
