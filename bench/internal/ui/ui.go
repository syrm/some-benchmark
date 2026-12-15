// Package ui writes the progress of bench to the standard error: plain lines, and one line a
// program marked ✓ (done), - (skipped) or ✗ (failed), in color on a terminal.
package ui

import (
	"fmt"
	"io"
	"os"
)

// Out receives every line (tests set it to io.Discard).
var Out io.Writer = os.Stderr

// Colors, empty when the standard error is not a terminal.
var Red, Green, Yellow, Dim, Reset string

func init() {
	if fi, err := os.Stderr.Stat(); err == nil && fi.Mode()&os.ModeCharDevice != 0 {
		Red, Green, Yellow, Dim, Reset = "\x1b[31m", "\x1b[32m", "\x1b[33m", "\x1b[2m", "\x1b[0m"
	}
}

// Log writes one line.
func Log(format string, a ...any) { fmt.Fprintf(Out, format+"\n", a...) }

// OK marks a program done, with an optional detail.
func OK(label, detail string) {
	fmt.Fprintf(Out, "  %s✓%s %-18s %s\n", Green, Reset, label, Dim+detail+Reset)
}

// Skip marks a program skipped, and why.
func Skip(label, why string) {
	fmt.Fprintf(Out, "  %s-%s %-18s %s\n", Yellow, Reset, label, Yellow+why+Reset)
}

// Fail marks a program failed, and why.
func Fail(label, why string) {
	fmt.Fprintf(Out, "  %s✗%s %-18s %s\n", Red, Reset, label, Red+why+Reset)
}
