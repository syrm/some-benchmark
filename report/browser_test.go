package main

import (
	"context"
	"encoding/json"
	"errors"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strings"
	"testing"
	"time"

	"github.com/chromedp/chromedp"
)

// browser starts a headless Chrome for one test: REPORT_BROWSER, or the Chrome or Chromium that
// chromedp finds. The test is skipped when there is none.
func browser(t *testing.T) context.Context {
	t.Helper()
	opts := chromedp.DefaultExecAllocatorOptions[:]
	if path := os.Getenv("REPORT_BROWSER"); path != "" {
		opts = append(opts, chromedp.ExecPath(path))
	}
	alloc, cancelAlloc := chromedp.NewExecAllocator(context.Background(), opts...)
	ctx, cancelCtx := chromedp.NewContext(alloc)
	t.Cleanup(func() { cancelCtx(); cancelAlloc() })
	// The first run starts the browser, which lives as long as ctx: no timeout on it.
	if err := chromedp.Do(ctx); err != nil {
		if errors.Is(err, exec.ErrNotFound) || strings.Contains(err.Error(), "executable file not found") {
			t.Skipf("no Chrome or Chromium (set REPORT_BROWSER): %v", err)
		}
		t.Fatal(err)
	}
	ctx, cancelTimeout := context.WithTimeout(ctx, 60*time.Second)
	t.Cleanup(cancelTimeout)
	return ctx
}

// The page works in a browser, on the data of the committed report.html (its historical rows).
func TestDOM(t *testing.T) {
	committed, err := os.ReadFile("../report.html")
	if err != nil {
		t.Fatal(err)
	}
	m := regexp.MustCompile(`(?s)<script[^>]*id="data"[^>]*>(.*?)</script>`).FindSubmatch(committed)
	if m == nil {
		t.Fatal("historical report payload missing")
	}
	var data map[string]any
	if err := json.Unmarshal(m[1], &data); err != nil {
		t.Fatal(err)
	}
	// Exercise the historical rows, but use an ordinary name containing markup characters.
	data["tables"].(map[string]any)["multi"].([]any)[0].(map[string]any)["algo"] = "N < 8 & <em>exact</em>"
	// An écosystème table: the rows of the single-thread table under another key.
	tables := data["tables"].(map[string]any)
	tables["eco-single"] = tables["single"]
	payload, _ := json.Marshal(data)
	page := strings.Replace(string(template), "/*DATA*/null", string(payload), 1)
	path := filepath.Join(t.TempDir(), "report.html")
	if err := os.WriteFile(path, []byte(page), 0o644); err != nil {
		t.Fatal(err)
	}
	check := `(() => {
const assert = (flag, what) => { if (!flag) throw Error('DOM test failed: ' + what); };
const row = () => document.querySelector('#t tr.row');
assert(row().querySelector('b').textContent === 'N < 8 & <em>exact</em>' && !row().querySelector('em'), 'escaped name');
row().click();
assert(row().getAttribute('aria-expanded') === 'true' && document.querySelector('.det tbody tr'), 'details open');
assert(document.querySelector('.det a.src[href*="/blob/"]'), 'source link');
assert([...document.querySelectorAll('#t th[title]')].some(th => th.title.includes('Compilation')), 'language tooltip');
row().dispatchEvent(new KeyboardEvent('keydown', {key:'Enter', bubbles:true}));
assert(!document.querySelector('.det') && row() === document.activeElement, 'details closed by keyboard');
const shown = () => [...document.querySelectorAll('#tbl button')].filter(b => !b.hidden).map(b => b.dataset.v).join(' ');
assert(!document.querySelector('#cat').hidden && !shown().includes('eco'), 'langage pur tables');
document.querySelector('#cat [data-v="eco"]').click();
assert(shown() === 'eco-single' && document.querySelector('#tbl [data-v="eco-single"]').getAttribute('aria-pressed') === 'true' && document.querySelector('#podh').textContent.includes('écosystème'), 'écosystème category');
document.querySelector('#cat [data-v="pur"]').click();
assert(document.querySelector('#tbl [data-v="multi"]').getAttribute('aria-pressed') === 'true', 'back to langage pur');
document.querySelector('#tbl [data-v="single"]').click();
document.querySelector('#met [data-v="mem"]').click();
assert(document.querySelector('#gridh').textContent.includes('Mémoire') && document.querySelectorAll('#pod .r').length > 0, 'memory metric');
const version = document.querySelector('#pick');
assert(version.options.length > 1, 'versions');
version.selectedIndex = 1;
version.dispatchEvent(new Event('change'));
assert(document.querySelector('#old').textContent.includes('rapport du tag'), 'old version');
version.selectedIndex = 0;
version.dispatchEvent(new Event('change'));
assert(!document.querySelector('#old').textContent, 'current version');
return true;
})()`
	ctx := browser(t)
	if err := chromedp.Do(ctx, chromedp.Navigate("file://"+path)); err != nil {
		t.Fatal(err)
	}
	ok, err := chromedp.Run(ctx, chromedp.Evaluate[bool](check))
	if err != nil {
		t.Fatal(err)
	}
	if !ok {
		t.Fatal("DOM test failed")
	}
}
