6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 13343427089290897678).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 0.590 | 0.588 – 0.593 | 0.588 | 0.593 | 0.945 | 365.8 |
| `c-opt` | 0.592 | 0.588 – 0.595 | 0.588 | 0.595 | 0.925 | 365.8 |
| `c` (témoin, non classé) | 0.630 | 0.623 – 0.636 | 0.623 | 0.636 | 0.926 | 365.9 |
| `rust` (témoin, non classé) | 0.733 | 0.729 – 0.736 | 0.729 | 0.736 | 1.112 | 365.8 |
| `zig-opt` | 0.833 | 0.830 – 0.837 | 0.830 | 0.837 | 1.065 | 366.9 |
| `c-single` (témoin, non classé) | 0.926 | 0.922 – 0.931 | 0.922 | 0.931 | 0.922 | 365.4 |
| `zig` (témoin, non classé) | 1.066 | 1.060 – 1.073 | 1.060 | 1.073 | 1.741 | 366.9 |
| `csharp-opt` | 1.246 | 1.228 – 1.256 | 1.228 | 1.256 | 1.796 | 759.9 |
| `csharp` (témoin, non classé) | 1.247 | 1.231 – 1.260 | 1.231 | 1.260 | 1.792 | 759.9 |
| `rust-single` (témoin, non classé) | 1.316 | 1.309 – 1.324 | 1.309 | 1.324 | 1.311 | 365.6 |
| `tenor-opt` | 1.486 | 1.483 – 1.500 | 1.483 | 1.500 | 2.467 | 500.9 |
| `tenor` (témoin, non classé) | 1.488 | 1.483 – 1.495 | 1.483 | 1.495 | 2.470 | 500.9 |
| `go-opt` | 1.552 | 1.446 – 1.573 | 1.446 | 1.573 | 2.689 | 804.6 |
| `go` (témoin, non classé) | 1.557 | 1.495 – 1.591 | 1.495 | 1.591 | 2.697 | 804.8 |
| `nim-opt` | 1.619 | 1.615 – 1.633 | 1.615 | 1.633 | 2.012 | 852.6 |
| `nim` (témoin, non classé) | 1.626 | 1.610 – 1.632 | 1.610 | 1.632 | 2.018 | 852.6 |
| `zig-single` (témoin, non classé) | 1.732 | 1.723 – 1.735 | 1.723 | 1.735 | 1.726 | 365.8 |
| `csharp-single` (témoin, non classé) | 1.738 | 1.639 – 1.748 | 1.639 | 1.748 | 1.770 | 759.2 |
| `java-opt` | 1.744 | 1.730 – 1.758 | 1.730 | 1.758 | 2.500 | 975.8 |
| `java` (témoin, non classé) | 1.958 | 1.874 – 1.970 | 1.874 | 1.970 | 2.632 | 974.4 |
| `go-single` (témoin, non classé) | 2.003 | 1.895 – 2.045 | 1.895 | 2.045 | 2.685 | 804.7 |
| `nim-single` (témoin, non classé) | 2.017 | 2.013 – 2.025 | 2.013 | 2.025 | 2.010 | 852.3 |
| `java-single` (témoin, non classé) | 2.023 | 2.015 – 2.062 | 2.015 | 2.062 | 2.331 | 938.1 |
| `tenor-single` (témoin, non classé) | 2.475 | 2.468 – 2.481 | 2.468 | 2.481 | 2.466 | 500.8 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.805 | 0.799 – 0.809 | conforme |
| `c-opt` | `c` | 0.939 | 0.934 – 0.950 | conforme |
| `csharp-opt` | `csharp` | 0.999 | 0.985 – 1.015 | copie justifiée : copy of csharp (multi); overlap 0.98 x, Parallel.For 1.02 x, family 9 (spans) 1.08 x the multi (JOURNAL.md, opt table, revcomp: famille 9) |
| `go-opt` | `go` | 1.006 | 0.665 – 1.416 | copie justifiée : copy of go (multi); overlapping fill and compaction 0.99 x, family 9 (subslices) no gain in time (JOURNAL.md, opt table, revcomp: famille 9) |
| `java-opt` | `java-single` | 0.897 | 0.845 – 0.909 | conforme |
| `nim-opt` | `nim` | 0.996 | 0.994 – 1.010 | copie justifiée : copy of nim (multi); overlapping fill and compaction 1.01 x, family 9 (mpairs) 1.03 x the multi (JOURNAL.md, opt table, revcomp: famille 9) |
| `tenor-opt` | `tenor` | 0.999 | 0.994 – 1.007 | copie justifiée : copy of tenor (multi); overlapping fill and compaction took 1.03 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.781 | 0.776 – 0.785 | conforme |
