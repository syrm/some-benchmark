6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 633030728057883518).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 0.599 | 0.593 – 0.613 | 0.593 | 0.613 | 0.949 | 365.8 |
| `c-opt` | 0.605 | 0.601 – 0.607 | 0.601 | 0.607 | 0.932 | 365.8 |
| `c` (témoin, non classé) | 0.624 | 0.617 – 0.631 | 0.617 | 0.631 | 0.918 | 365.8 |
| `rust` (témoin, non classé) | 0.745 | 0.744 – 0.750 | 0.744 | 0.750 | 1.126 | 365.8 |
| `zig-opt` | 0.840 | 0.836 – 0.844 | 0.836 | 0.844 | 1.072 | 366.9 |
| `c-single` (témoin, non classé) | 0.913 | 0.907 – 0.914 | 0.907 | 0.914 | 0.908 | 365.5 |
| `zig` (témoin, non classé) | 1.074 | 1.066 – 1.081 | 1.066 | 1.081 | 1.748 | 366.9 |
| `csharp-opt` | 1.250 | 1.245 – 1.256 | 1.245 | 1.256 | 1.802 | 760.0 |
| `csharp` (témoin, non classé) | 1.252 | 1.247 – 1.265 | 1.247 | 1.265 | 1.805 | 759.8 |
| `rust-single` (témoin, non classé) | 1.331 | 1.326 – 1.334 | 1.326 | 1.334 | 1.325 | 365.6 |
| `tenor-opt` | 1.498 | 1.497 – 1.513 | 1.497 | 1.513 | 2.482 | 501.0 |
| `tenor` (témoin, non classé) | 1.503 | 1.499 – 1.506 | 1.499 | 1.506 | 2.487 | 500.9 |
| `go` (témoin, non classé) | 1.529 | 1.499 – 1.558 | 1.499 | 1.558 | 2.643 | 804.8 |
| `go-opt` | 1.541 | 1.493 – 1.567 | 1.493 | 1.567 | 2.665 | 804.7 |
| `nim` (témoin, non classé) | 1.632 | 1.623 – 1.640 | 1.623 | 1.640 | 2.021 | 852.5 |
| `nim-opt` | 1.632 | 1.627 – 1.636 | 1.627 | 1.636 | 2.022 | 850.8 |
| `csharp-single` (témoin, non classé) | 1.693 | 1.640 – 1.752 | 1.640 | 1.752 | 1.723 | 759.2 |
| `zig-single` (témoin, non classé) | 1.732 | 1.727 – 1.740 | 1.727 | 1.740 | 1.725 | 365.8 |
| `java-opt` | 1.760 | 1.703 – 1.796 | 1.703 | 1.796 | 2.548 | 976.9 |
| `java` (témoin, non classé) | 1.973 | 1.950 – 1.981 | 1.950 | 1.981 | 2.631 | 977.7 |
| `go-single` (témoin, non classé) | 1.997 | 1.828 – 2.035 | 1.828 | 2.035 | 2.649 | 804.5 |
| `nim-single` (témoin, non classé) | 2.025 | 2.019 – 2.026 | 2.019 | 2.026 | 2.017 | 852.2 |
| `java-single` (témoin, non classé) | 2.071 | 2.064 – 2.076 | 2.064 | 2.076 | 2.369 | 975.4 |
| `tenor-single` (témoin, non classé) | 2.488 | 2.469 – 2.492 | 2.469 | 2.492 | 2.478 | 500.8 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.804 | 0.795 – 0.818 | conforme |
| `c-opt` | `c` | 0.969 | 0.957 – 0.978 | conforme |
| `csharp-opt` | `csharp` | 0.998 | 0.987 – 1.005 | copie justifiée : copy of csharp (multi); overlap 0.98 x, Parallel.For 1.02 x, family 9 (spans) 1.08 x the multi (JOURNAL.md, opt table, revcomp: famille 9) |
| `go-opt` | `go` | 1.008 | 0.824 – 1.037 | copie justifiée : copy of go (multi); overlapping fill and compaction 0.99 x, family 9 (subslices) no gain in time (JOURNAL.md, opt table, revcomp: famille 9) |
| `java-opt` | `java` | 0.892 | 0.847 – 0.918 | conforme |
| `nim-opt` | `nim` | 0.999 | 0.993 – 1.006 | copie justifiée : copy of nim (multi); overlapping fill and compaction 1.01 x, family 9 (mpairs) 1.03 x the multi (JOURNAL.md, opt table, revcomp: famille 9) |
| `tenor-opt` | `tenor` | 0.997 | 0.995 – 1.005 | copie justifiée : copy of tenor (multi); overlapping fill and compaction took 1.03 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.782 | 0.778 – 0.788 | conforme |
