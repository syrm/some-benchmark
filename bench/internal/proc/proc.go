// Package proc runs the programs of the benchmarks: with a time limit that also stops their child
// processes, exit statuses as a shell gives them, and shell quoting of command lines.
package proc

import (
	"context"
	"errors"
	"io"
	"os"
	"os/exec"
	"strings"
	"syscall"
	"time"
)

// Exit statuses as a shell gives them.
const (
	TimedOut = 124 // the program exceeded its time limit (as timeout(1))
	NotFound = 127 // the program cannot start
)

// Run runs argv with its standard input read from the file stdin and its standard output written
// to stdout (nil: discarded); its standard error is discarded. After timeout (0: none) the program
// and its children are killed. Run returns the wall time and the exit status: 0, the status of the
// program, TimedOut, 128+N when a signal N killed it, or NotFound.
func Run(argv []string, stdin string, stdout io.Writer, timeout time.Duration) (time.Duration, int) {
	in, err := os.Open(stdin)
	if err != nil {
		return 0, 1
	}
	defer in.Close()
	ctx := context.Background()
	if timeout > 0 {
		var cancel context.CancelFunc
		ctx, cancel = context.WithTimeout(ctx, timeout)
		defer cancel()
	}
	cmd := exec.CommandContext(ctx, argv[0], argv[1:]...)
	cmd.Stdin, cmd.Stdout = in, stdout
	// Its own process group, so that the time limit stops the children too (multiprocessing).
	cmd.SysProcAttr = &syscall.SysProcAttr{Setpgid: true}
	cmd.Cancel = func() error { return syscall.Kill(-cmd.Process.Pid, syscall.SIGKILL) }
	cmd.WaitDelay = time.Second
	start := time.Now()
	err = cmd.Run()
	elapsed := time.Since(start)
	return elapsed, status(ctx, err)
}

func status(ctx context.Context, err error) int {
	if err == nil {
		return 0
	}
	if ctx.Err() == context.DeadlineExceeded {
		return TimedOut
	}
	var ee *exec.ExitError
	if !errors.As(err, &ee) {
		return NotFound
	}
	if ws, ok := ee.Sys().(syscall.WaitStatus); ok && ws.Signaled() {
		return 128 + int(ws.Signal())
	}
	return ee.ExitCode()
}

// ExitCode is the exit status of a finished command: 0, its status, or 1 when it could not run.
func ExitCode(err error) int {
	var ee *exec.ExitError
	switch {
	case err == nil:
		return 0
	case errors.As(err, &ee) && ee.ExitCode() > 0:
		return ee.ExitCode()
	}
	return 1
}

// Have says whether the program name is on the PATH.
func Have(name string) bool {
	_, err := exec.LookPath(name)
	return err == nil
}

// Quote writes argv as one shell command line, each argument quoted as bash printf %q does.
func Quote(argv []string) string {
	q := make([]string, len(argv))
	for i, a := range argv {
		q[i] = quote(a)
	}
	return strings.Join(q, " ")
}

func quote(s string) string {
	if s == "" {
		return "''"
	}
	var b strings.Builder
	for _, r := range s {
		if !(r >= 'a' && r <= 'z' || r >= 'A' && r <= 'Z' || r >= '0' && r <= '9' || strings.ContainsRune("_@%+=:,./-", r)) {
			b.WriteByte('\\')
		}
		b.WriteRune(r)
	}
	return b.String()
}
