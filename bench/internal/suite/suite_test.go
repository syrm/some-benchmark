package suite

import (
	"os"
	"path/filepath"
	"slices"
	"testing"
)

func TestNatural(t *testing.T) {
	labels := []string{"rust-10", "c", "rust-7", "rust", "c-single", "rust-7b"}
	slices.SortFunc(labels, Natural)
	if want := []string{"c", "c-single", "rust", "rust-7", "rust-7b", "rust-10"}; !slices.Equal(labels, want) {
		t.Errorf("%v, want %v", labels, want)
	}
}

func TestSizes(t *testing.T) {
	file := filepath.Join(t.TempDir(), SizesFile)
	text := "# comment\nzstd           | 4 1      | 1 1      | all | 4 1\nfasta | 100 | 10 | go\n"
	if err := os.WriteFile(file, []byte(text), 0o644); err != nil {
		t.Fatal(err)
	}
	s, err := ReadSizes(file, "fasta")
	if err != nil || s != (Sizes{"100", "10", "go", "-"}) {
		t.Fatalf("%+v %v", s, err)
	}
	if !s.In("single", "go") || s.In("multi", "go") || !s.In("multi", "rust") || !s.In("single", "c-single") || !s.In("opt", "c-opt") || s.In("all", "c-opt") {
		t.Error("tables of the programs")
	}
	if got := s.Tables(); !slices.Equal(got, [][2]string{{"multi", "100"}, {"single", "10"}}) {
		t.Errorf("tables %v", got)
	}
	if z, _ := ReadSizes(file, "zstd"); !slices.Equal(z.Tables(), [][2]string{{"all", "4 1"}, {"opt", "4 1"}}) {
		t.Errorf("zstd %+v", z)
	}
	if _, err := ReadSizes(file, "nbody"); err == nil {
		t.Error("nbody: no error")
	}
	if err := WriteSizes(file, "fasta", Sizes{"200", "20", "go", "200"}); err != nil {
		t.Fatal(err)
	}
	b, _ := os.ReadFile(file)
	if want := "# comment\nzstd           | 4 1      | 1 1      | all | 4 1\nfasta          | 200      | 20       | go  | 200\n"; string(b) != want {
		t.Errorf("%q", b)
	}
}
