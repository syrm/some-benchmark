package page

import (
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
)

// A report rendered elsewhere must not inherit the rendering machine's CPU.
func TestModelAndDigest(t *testing.T) {
	root := t.TempDir()
	base := filepath.Join(root, "algos/revcomp/bin/results")
	os.MkdirAll(filepath.Dir(base), 0o755)
	os.WriteFile(base+".json", []byte(`{"results":[]}`), 0o644)
	for _, want := range []struct{ model, digest string }{{"modèle CPU non renseigné", ""}, {"test CPU", strings.Repeat("a", 64)}} {
		d, err := Build(root, "")
		if err != nil {
			t.Fatal(err)
		}
		if d.Model != want.model || d.Tables.Multi[0].StdoutSha256 != want.digest {
			t.Fatalf("model %q digest %q, want %+v", d.Model, d.Tables.Multi[0].StdoutSha256, want)
		}
		os.WriteFile(base+".stdout-sha256", []byte(strings.Repeat("a", 64)), 0o644)
		os.WriteFile(base+".model", []byte("test CPU\n"), 0o644)
	}
	os.WriteFile(base+".stdout-sha256", []byte("invalid"), 0o644)
	if _, err := Build(root, ""); err == nil || !strings.Contains(err.Error(), "invalid stdout SHA-256") {
		t.Fatalf("invalid digest accepted: %v", err)
	}
}

func TestOptionsAndSummary(t *testing.T) {
	tool, opts := options(`env GOAMD64=v3 go build -o bin/x "./a b" -ldflags '-s -w'`)
	if tool != "go" || !slices.Equal(opts, []string{"GOAMD64=v3", "build", "-ldflags", "-s -w"}) {
		t.Fatalf("%q %q", tool, opts)
	}
	s := summary([]string{"clang -O3 -fopenmp a.c -o bin/x", "clang -O3 b.c -o bin/y -lgmp", "clang -O3 -fopenmp c.c", ""})
	if s.Tool != "clang" || !slices.Equal(s.Common, []string{"-O3", "-fopenmp"}) || !slices.Equal(s.Some, []string{"-lgmp"}) || s.Programs != 3 {
		t.Fatalf("%+v", s)
	}
	if v := variantOf("fasta-clang-3.c", "fasta", "clang"); v != "3" {
		t.Fatalf("variant %q", v)
	}
}

func TestSourcePaths(t *testing.T) {
	files := []string{"algos/fasta/single/c/main.c", "algos/fasta/multi/rust/src/main.rs", "algos/fasta/multi/rust/Cargo.toml",
		"algos/fasta/opt/tenor/Fasta.tenor", "algos/fasta/opt/tenor/Symbol.tenor", "algos/fasta/multi/tenor-x/A.tenor",
		"algos/fasta/eco-single/go/main.go", "algos/fasta/eco-multi/rust-x/src/main.rs", "algos/fasta/eco-multi/rust-x/Cargo.toml",
		"algos/fasta/eco-single/c/json-c/main.c", "algos/fasta/eco-single/c/.DS_Store", "algos/fasta/eco-multi/c/libuv/main.c"}
	content := func(p string) string {
		if strings.HasSuffix(p, "Fasta.tenor") {
			return "public static void main(String[] a) {}"
		}
		return ""
	}
	got := sourcePaths("fasta", files, content)
	want := map[string]Source{"c-single": {"algos/fasta/single/c/main.c", false}, "rust": {"algos/fasta/multi/rust/src/main.rs", false},
		"tenor-opt": {"algos/fasta/opt/tenor/Fasta.tenor", false}, "tenor-x": {"algos/fasta/multi/tenor-x/A.tenor", false},
		"go-eco-single": {"algos/fasta/eco-single/go/main.go", false}, "rust-x-eco": {"algos/fasta/eco-multi/rust-x/src/main.rs", false},
		"c-json-c-eco-single": {"algos/fasta/eco-single/c/json-c/main.c", false}, "c-libuv-eco": {"algos/fasta/eco-multi/c/libuv/main.c", false}}
	if len(got) != len(want) {
		t.Fatalf("%v", got)
	}
	for k, v := range want {
		if got[k] != v {
			t.Errorf("%s: %v, want %v", k, got[k], v)
		}
	}
}

// The écosystème results go to their own tables, never into the langage pur ones.
func TestEcoTables(t *testing.T) {
	root := t.TempDir()
	bin := filepath.Join(root, "algos/zstd/bin")
	os.MkdirAll(bin, 0o755)
	for table, label := range map[string]string{"eco-single": "c-eco-single", "eco-multi": "c-eco"} {
		os.WriteFile(filepath.Join(bin, "results-"+table+"-cpu8.json"),
			[]byte(`{"results":[{"name":"`+label+`","measurements":[{"exit_code":0}]}]}`), 0o644)
	}
	d, err := Build(root, "8")
	if err != nil {
		t.Fatal(err)
	}
	tb := d.Tables
	if len(tb.Multi)+len(tb.Single)+len(tb.Opt) != 0 || len(tb.EcoSingle) != 1 || len(tb.EcoMulti) != 1 ||
		tb.EcoSingle[0].Programs[0].Name != "c-eco-single" || tb.EcoMulti[0].Programs[0].Lang != "c" {
		t.Fatalf("%+v", tb)
	}
	if k := tableKeys(map[string]any{"eco-single": 0, "opt": 0, "eco-multi": 0, "multi": 0}); !slices.Equal(k, []string{"multi", "opt", "eco-multi", "eco-single"}) {
		t.Errorf("order %v", k)
	}
}
