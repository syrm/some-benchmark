package main

import (
	"encoding/json"
	"os"
	"path/filepath"
	"testing"
)

func TestCompareVersions(t *testing.T) {
	for _, c := range []struct {
		a, b string
		want int
	}{
		{"1.10.0", "1.9.9", 1}, {"27.0.1.1", "27.0.1", 1}, {"2.4.2", "2.4.2", 0}, {"0.17.1", "0.18.0", -1},
	} {
		if got := compareVersions(c.a, c.b); got != c.want {
			t.Errorf("compareVersions(%q, %q) = %d, want %d", c.a, c.b, got, c.want)
		}
	}
	if got := newest([]string{"3.9.12", "3.10.3", "3.10.0"}); got != "3.10.3" {
		t.Errorf("newest: %s", got)
	}
}

// Reading toolchains.json and writing it back gives the same file: an update changes only the
// entries it pins.
func TestWritePinsRoundTrip(t *testing.T) {
	orig, err := os.ReadFile("../toolchains.json")
	if err != nil {
		t.Skip("no toolchains.json")
	}
	pins := map[string]pin{}
	if err := json.Unmarshal(orig, &pins); err != nil {
		t.Fatal(err)
	}
	out := filepath.Join(t.TempDir(), "toolchains.json")
	if err := writePins(out, pins); err != nil {
		t.Fatal(err)
	}
	got, _ := os.ReadFile(out)
	if string(got) != string(orig) {
		t.Errorf("toolchains.json written back differs:\n%s\nwant:\n%s", got, orig)
	}
}
