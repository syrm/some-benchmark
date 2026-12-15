package proc

import (
	"bytes"
	"testing"
	"time"
)

func TestPinCPUs(t *testing.T) {
	// 4 cores with 2 SMT siblings each: CPU c and c+4 share core c.
	topo := "# CPU,Core\n0,0\n1,1\n2,2\n3,3\n4,0\n5,1\n6,2\n7,3\n"
	for _, c := range []struct {
		n             int
		allowed, want string
	}{
		{2, "0-7", "1,2"},         // core 0 left to the system
		{4, "0-7", "0,1,2,3"},     // every core
		{6, "0-7", "0,1,2,3,4,5"}, // then siblings
		{2, "2,3,6-7", "2,3"},     // restricted mask: cores 2 and 3
		{1, "2,3,6-7", "3"},       // the first allowed core left to the system
		{1, "5", "5"},
	} {
		if got, err := PinCPUs(c.n, c.allowed, topo); err != nil || got != c.want {
			t.Errorf("PinCPUs(%d, %q) = %q, %v; want %q", c.n, c.allowed, got, err, c.want)
		}
	}
	if _, err := PinCPUs(2, "5", topo); err == nil {
		t.Error("2 CPUs within one: no error")
	}
}

func TestRun(t *testing.T) {
	var out bytes.Buffer
	if _, code := Run([]string{"sh", "-c", "cat; exit 3"}, "proc.go", &out, 0); code != 3 || out.Len() == 0 {
		t.Errorf("exit status %d, %d bytes", code, out.Len())
	}
	// The time limit stops the children too: sh waits for sleep, which must not outlive it.
	start := time.Now()
	if _, code := Run([]string{"sh", "-c", "sleep 5 & wait"}, "/dev/null", nil, 200*time.Millisecond); code != TimedOut {
		t.Errorf("exit status %d, want %d", code, TimedOut)
	}
	if time.Since(start) > 3*time.Second {
		t.Error("the time limit did not stop the program")
	}
	if _, code := Run([]string{"no-such-program-here"}, "/dev/null", nil, 0); code != NotFound {
		t.Errorf("exit status %d, want %d", code, NotFound)
	}
}

func TestQuote(t *testing.T) {
	if got := Quote([]string{"env", "RUSTFLAGS=-C target-cpu=native", "", "a$b"}); got != `env RUSTFLAGS=-C\ target-cpu=native '' a\$b` {
		t.Error(got)
	}
}
