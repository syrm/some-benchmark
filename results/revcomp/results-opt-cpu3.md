5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 2382315053403000236).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.596 | – | 0.594 | 0.599 | 0.924 | 414.3 |
| `c` (témoin, non classé) | 0.627 | – | 0.618 | 0.633 | 0.921 | 365.9 |
| `rust-opt` | 0.671 | – | 0.666 | 0.673 | 1.163 | 365.8 |
| `c-single` (témoin, non classé) | 0.902 | – | 0.895 | 0.911 | 0.897 | 365.6 |
| `rust` (témoin, non classé) | 0.911 | – | 0.910 | 0.912 | 1.287 | 365.8 |
| `zig-opt` | 1.061 | – | 1.055 | 1.065 | 1.735 | 366.9 |
| `zig` (témoin, non classé) | 1.062 | – | 1.050 | 1.066 | 1.737 | 366.9 |
| `csharp` (témoin, non classé) | 1.239 | – | 1.234 | 1.249 | 1.789 | 759.9 |
| `csharp-opt` | 1.244 | – | 1.228 | 1.247 | 1.791 | 759.9 |
| `rust-single` (témoin, non classé) | 1.359 | – | 1.351 | 1.442 | 1.353 | 365.6 |
| `tenor-opt` | 1.469 | – | 1.458 | 1.469 | 2.445 | 500.9 |
| `tenor` (témoin, non classé) | 1.469 | – | 1.465 | 1.477 | 2.447 | 500.9 |
| `go` (témoin, non classé) | 1.527 | – | 1.488 | 1.551 | 2.644 | 804.8 |
| `go-opt` | 1.548 | – | 1.514 | 1.562 | 2.682 | 804.8 |
| `nim-opt` | 1.618 | – | 1.617 | 1.625 | 2.008 | 852.4 |
| `nim` (témoin, non classé) | 1.621 | – | 1.618 | 1.625 | 2.011 | 852.4 |
| `csharp-single` (témoin, non classé) | 1.640 | – | 1.625 | 1.736 | 1.671 | 759.2 |
| `tenor-single` (témoin, non classé) | 1.643 | – | 1.639 | 1.644 | 1.635 | 500.8 |
| `java-opt` | 1.695 | – | 1.685 | 1.768 | 2.514 | 918.2 |
| `zig-single` (témoin, non classé) | 1.720 | – | 1.718 | 1.731 | 1.712 | 365.8 |
| `java` (témoin, non classé) | 1.960 | – | 1.885 | 1.996 | 2.625 | 975.6 |
| `nim-single` (témoin, non classé) | 2.006 | – | 2.004 | 2.010 | 1.998 | 852.2 |
| `go-single` (témoin, non classé) | 2.009 | – | 1.972 | 2.020 | 2.689 | 804.6 |
| `java-single` (témoin, non classé) | 2.051 | – | 1.941 | 2.057 | 2.351 | 973.7 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.737 | 0.731 – 0.739 | conforme |
| `c-opt` | `c` | 0.951 | 0.939 – 0.964 | conforme |
| `csharp-opt` | `csharp` | 1.004 | 0.995 – 1.008 | copie justifiée : copy of csharp (multi); overlap 0.98 x, Parallel.For 1.02 x the multi (JOURNAL.md, opt table) |
| `go-opt` | `go` | 1.013 | 0.991 – 1.050 | copie justifiée : copy of go (multi); overlapping fill and compaction 0.99 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.865 | 0.845 – 0.931 | conforme |
| `nim-opt` | `nim` | 0.998 | 0.995 – 1.003 | copie justifiée : copy of nim (multi); overlapping fill and compaction 1.01 x the multi (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 1.000 | 0.989 – 1.003 | copie justifiée : copy of tenor (multi); overlapping fill and compaction took 1.03 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.999 | 0.990 – 1.010 | copie justifiée : copy of zig (multi); overlapping fill and compaction 0.99 x the multi (JOURNAL.md, opt table) |
