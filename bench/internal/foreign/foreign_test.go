package foreign

import (
	"bytes"
	"encoding/json"
	"os"
	"path/filepath"
	"strings"
	"testing"
)

func TestClassify(t *testing.T) {
	for _, c := range []struct{ lang, exe, dso, mode, sym, kind, lib string }{
		{"rust", "zstd-rust", "[kernel.kallsyms]", "k", "do_syscall_64", "kernel", ""},
		{"go", "x", "taskset", ".", "main", "kernel", ""},
		{"java", "java", "[unknown]", ".", "0x7f", "lang", ""},
		{"zig", "x", "[unknown]", ".", "0x7f", "unknown", ""},
		{"java", "java", "/usr/lib/jvm/lib/server/libjvm.so", ".", "GC", "lang", ""},
		{"zig", "zstd-zig", "zstd-zig", ".", "ZSTD_compress2", "foreign", "libzstd"},
		{"c", "zstd-c", "zstd-c", ".", "ZSTD_compress2", "lang", ""},
		{"c", "x", "/usr/lib/libgmp.so.10.5.0", ".", "__gmpn_mul", "lang", ""},
		{"c", "x", "/usr/lib/libstdc++.so.6", ".", "x", "foreign", "libstdc++"},
		{"rust", "x", "/usr/lib/libc.so.6", ".", "__GI___libc_malloc", "lang", ""},
		{"rust", "x", "/usr/lib/libc.so.6", ".", "_int_free.isra.0", "lang", ""},
		{"rust", "x", "/usr/lib/libc.so.6", ".", "memcpy", "foreign", "libc"},
		{"nim", "x", "/usr/lib/libzstd.so.1.5.7", ".", "ZSTD_x", "foreign", "libzstd"},
	} {
		kind, lib := Classify(c.lang, c.exe, c.dso, c.mode, c.sym, false)
		if kind != c.kind || lib != c.lib {
			t.Errorf("%+v: got %s %q", c, kind, lib)
		}
	}
}

func TestAnalyzeAndMerge(t *testing.T) {
	report := "    60.00%  zstd-go  [.] main.main\n" +
		"    30.04%  libzstd.so.1.5.7  [.] ZSTD_compressBlock\n" +
		"     5.00%  libc.so.6  [.] memcpy\n" +
		"     4.96%  [kernel.kallsyms]  [k] clear_page\n"
	r := Analyze(report, "go", "zstd-go", false)
	if r.Lang != 60 || r.Foreign != 35 || r.Kernel != 5 || len(r.Libs) != 2 || r.Libs[0].Lib != "libzstd" {
		t.Fatalf("%+v", r)
	}
	path := filepath.Join(t.TempDir(), "foreign.json")
	os.WriteFile(path, []byte(`{"c": {"lang": 1, "foreign": 0, "kernel": 0, "unknown": 0, "stripped": false, "libs": {"b": 2, "a": 1}}}`), 0o644)
	line, _ := json.Marshal(map[string]Result{"go": r})
	var summary bytes.Buffer
	if err := Merge(strings.NewReader(string(line)+"\n"), path, &summary); err != nil {
		t.Fatal(err)
	}
	b, _ := os.ReadFile(path)
	// The kept entry and its library order stay; the new one is added.
	if !strings.Contains(string(b), `"b": 2,`) || !strings.Contains(string(b), `"libzstd": 30`) || !strings.Contains(summary.String(), "étranger  35.0 %") {
		t.Fatalf("%s\n%s", b, summary.String())
	}
}
