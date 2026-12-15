// Command report makes report.html from the results of bench/ (make bench, make foreign):
//
//	report [CPU [OUT]]                 report.html (OUT, relative to the root) of the results of
//	                                   BENCH_CPU=CPU (make report)
//	report libs                        lists the programs that use a library outside the standard
//	                                   library of their language, with those libraries (make libs)
//
// The root is the nearest directory above the working directory that holds algos/ and bench-sizes.txt.
package main

import (
	_ "embed"
	"errors"
	"fmt"
	"io"
	"os"
	"path/filepath"
	"strings"
	"text/tabwriter"

	"somebenchmark/report/internal/libs"
	"somebenchmark/report/internal/page"
)

//go:embed template.html
var template []byte

func main() {
	if err := run(os.Args[1:]); err != nil {
		fmt.Fprintln(os.Stderr, err)
		os.Exit(1)
	}
}

func run(args []string) error {
	if len(args) > 2 {
		return errors.New("usage: report [CPU [OUT]] | report libs")
	}
	root, err := findRoot()
	if err != nil {
		return err
	}
	if len(args) == 1 && args[0] == "libs" {
		return libsTable(os.Stdout, filepath.Join(root, "algos"))
	}
	cpu, out := "", "report.html"
	if len(args) > 0 {
		cpu = args[0]
	}
	if len(args) > 1 {
		out = args[1]
	}
	d, err := page.Build(root, cpu)
	if err != nil {
		return err
	}
	out = filepath.Join(root, out)
	if err := page.Render(d, template, out); err != nil {
		return err
	}
	fmt.Println(out)
	return nil
}

// libsTable writes one line per program that uses a library outside its standard library: algorithm,
// table, label and libraries (companions in parentheses).
func libsTable(w io.Writer, algos string) error {
	programs, err := libs.Programs(algos)
	if err != nil {
		return err
	}
	tw := tabwriter.NewWriter(w, 0, 0, 2, ' ', 0)
	fmt.Fprintln(tw, "algo\ttableau\tprogramme\tbibliothèques")
	for _, p := range programs {
		if len(p.Libs) == 0 {
			continue
		}
		names := make([]string, len(p.Libs))
		for i, l := range p.Libs {
			names[i] = l
			if libs.Libs[l] == nil {
				names[i] = "(" + l + ")"
			}
		}
		fmt.Fprintf(tw, "%s\t%s\t%s\t%s\n", p.Algo, p.Table, p.Label, strings.Join(names, ", "))
	}
	return tw.Flush()
}

// findRoot returns the nearest directory above the working directory that holds algos/ and
// bench-sizes.txt, with its symbolic links resolved (the run commands are made relative to it).
func findRoot() (string, error) {
	dir, err := os.Getwd()
	if err != nil {
		return "", err
	}
	if dir, err = filepath.EvalSymlinks(dir); err != nil {
		return "", err
	}
	for {
		if fi, err := os.Stat(filepath.Join(dir, "algos")); err == nil && fi.IsDir() {
			if _, err := os.Stat(filepath.Join(dir, "bench-sizes.txt")); err == nil {
				return dir, nil
			}
		}
		parent := filepath.Dir(dir)
		if parent == dir {
			return "", errors.New("no directory with algos/ and bench-sizes.txt above the working directory")
		}
		dir = parent
	}
}
