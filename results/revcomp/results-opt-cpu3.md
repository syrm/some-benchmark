6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 11465137440203714577).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 0.593 | 0.586 – 0.600 | 0.586 | 0.600 | 0.949 | 365.8 |
| `c-opt` | 0.596 | 0.589 – 0.606 | 0.589 | 0.606 | 0.930 | 365.8 |
| `c` (témoin, non classé) | 0.640 | 0.632 – 0.644 | 0.632 | 0.644 | 0.938 | 365.8 |
| `rust` (témoin, non classé) | 0.738 | 0.731 – 0.741 | 0.731 | 0.741 | 1.120 | 365.8 |
| `zig-opt` | 0.842 | 0.830 – 0.846 | 0.830 | 0.846 | 1.075 | 366.9 |
| `c-single` (témoin, non classé) | 0.935 | 0.931 – 0.944 | 0.931 | 0.944 | 0.932 | 365.6 |
| `zig` (témoin, non classé) | 1.074 | 1.067 – 1.082 | 1.067 | 1.082 | 1.750 | 366.8 |
| `csharp` (témoin, non classé) | 1.246 | 1.241 – 1.259 | 1.241 | 1.259 | 1.801 | 759.9 |
| `csharp-opt` | 1.249 | 1.244 – 1.257 | 1.244 | 1.257 | 1.804 | 759.9 |
| `rust-single` (témoin, non classé) | 1.324 | 1.318 – 1.332 | 1.318 | 1.332 | 1.319 | 365.6 |
| `tenor-opt` | 1.494 | 1.492 – 1.497 | 1.492 | 1.497 | 2.477 | 500.9 |
| `tenor` (témoin, non classé) | 1.496 | 1.490 – 1.501 | 1.490 | 1.501 | 2.479 | 500.9 |
| `go` (témoin, non classé) | 1.543 | 1.505 – 1.584 | 1.505 | 1.584 | 2.668 | 804.7 |
| `go-opt` | 1.565 | 1.474 – 1.570 | 1.474 | 1.570 | 2.710 | 804.6 |
| `nim-opt` | 1.632 | 1.621 – 1.638 | 1.621 | 1.638 | 2.027 | 852.4 |
| `nim` (témoin, non classé) | 1.634 | 1.628 – 1.634 | 1.628 | 1.634 | 2.027 | 852.5 |
| `zig-single` (témoin, non classé) | 1.735 | 1.729 – 1.741 | 1.729 | 1.741 | 1.729 | 365.8 |
| `java-opt` | 1.749 | 1.715 – 1.766 | 1.715 | 1.766 | 2.530 | 974.4 |
| `csharp-single` (témoin, non classé) | 1.752 | 1.750 – 1.765 | 1.750 | 1.765 | 1.784 | 759.2 |
| `java` (témoin, non classé) | 1.964 | 1.914 – 1.976 | 1.914 | 1.976 | 2.636 | 974.4 |
| `nim-single` (témoin, non classé) | 2.024 | 2.014 – 2.034 | 2.014 | 2.034 | 2.018 | 852.3 |
| `go-single` (témoin, non classé) | 2.039 | 2.004 – 2.056 | 2.004 | 2.056 | 2.733 | 804.7 |
| `java-single` (témoin, non classé) | 2.072 | 2.035 – 2.080 | 2.035 | 2.080 | 2.366 | 973.6 |
| `tenor-single` (témoin, non classé) | 2.486 | 2.468 – 2.495 | 2.468 | 2.495 | 2.478 | 500.8 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.803 | 0.794 – 0.816 | conforme |
| `c-opt` | `c` | 0.931 | 0.916 – 0.944 | conforme |
| `csharp-opt` | `csharp` | 1.002 | 0.988 – 1.008 | copie justifiée : copy of csharp (multi); overlap 0.98 x, Parallel.For 1.02 x, family 9 (spans) 1.08 x the multi (JOURNAL.md, opt table, revcomp: famille 9) |
| `go-opt` | `go` | 1.014 | 0.823 – 1.228 | copie justifiée : copy of go (multi); overlapping fill and compaction 0.99 x, family 9 (subslices) no gain in time (JOURNAL.md, opt table, revcomp: famille 9) |
| `java-opt` | `java` | 0.891 | 0.844 – 0.974 | conforme |
| `nim-opt` | `nim` | 0.999 | 0.995 – 1.005 | copie justifiée : copy of nim (multi); overlapping fill and compaction 1.01 x, family 9 (mpairs) 1.03 x the multi (JOURNAL.md, opt table, revcomp: famille 9) |
| `tenor-opt` | `tenor` | 0.999 | 0.996 – 1.005 | copie justifiée : copy of tenor (multi); overlapping fill and compaction took 1.03 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.784 | 0.776 – 0.788 | conforme |
