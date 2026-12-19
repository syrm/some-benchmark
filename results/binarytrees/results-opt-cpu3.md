5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 5222377418833119200).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.472 | – | 0.467 | 0.477 | 1.377 | 66.3 |
| `tenor-opt` | 0.532 | – | 0.489 | 0.539 | 1.565 | 66.6 |
| `zig-opt` | 0.614 | – | 0.613 | 0.615 | 1.793 | 114.8 |
| `java-opt` | 1.232 | – | 1.210 | 1.509 | 2.974 | 897.4 |
| `java` (témoin, non classé) | 1.260 | – | 1.211 | 1.305 | 3.099 | 1044.7 |
| `nim-opt` | 1.786 | – | 1.770 | 1.799 | 5.248 | 132.5 |
| `nim` (témoin, non classé) | 2.165 | – | 2.142 | 2.176 | 5.848 | 148.8 |
| `java-single` (témoin, non classé) | 2.239 | – | 2.225 | 2.885 | 2.738 | 861.7 |
| `tenor` (témoin, non classé) | 2.658 | – | 2.638 | 2.701 | 7.553 | 42.7 |
| `tenor-single` (témoin, non classé) | 2.991 | – | 2.980 | 3.007 | 2.981 | 34.7 |
| `go` (témoin, non classé) | 4.467 | – | 4.455 | 4.498 | 12.926 | 100.6 |
| `go-opt` | 4.484 | – | 4.449 | 4.507 | 13.042 | 106.6 |
| `c` (témoin, non classé) | 4.583 | – | 4.564 | 4.619 | 12.951 | 113.9 |
| `zig` (témoin, non classé) | 4.759 | – | 4.748 | 4.772 | 13.461 | 115.1 |
| `nim-single` (témoin, non classé) | 5.588 | – | 5.583 | 5.608 | 5.571 | 116.0 |
| `rust-opt` | 5.875 | – | 5.869 | 5.879 | 16.605 | 81.9 |
| `rust` (témoin, non classé) | 5.888 | – | 5.856 | 5.916 | 16.635 | 82.0 |
| `csharp-single` (témoin, non classé) | 6.101 | – | 6.004 | 6.377 | 6.396 | 209.3 |
| `csharp-opt` | 6.190 | – | 6.014 | 6.283 | 6.476 | 211.2 |
| `csharp` (témoin, non classé) | 6.503 | – | 6.465 | 6.718 | 8.943 | 469.4 |
| `go-single` (témoin, non classé) | 6.928 | – | 6.871 | 6.956 | 13.569 | 63.5 |
| `c-single` (témoin, non classé) | 9.184 | – | 9.173 | 9.204 | 9.156 | 66.3 |
| `zig-single` (témoin, non classé) | 9.630 | – | 9.619 | 9.639 | 9.600 | 66.3 |
| `rust-single` (témoin, non classé) | 12.791 | – | 12.784 | 12.800 | 12.743 | 66.0 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.998 | 0.994 – 1.003 | copie justifiée : copy of rust (multi); dynamic blocks 0.99 x the multi, no standard arena (JOURNAL.md, opt table) |
| `c-opt` | `c` | 0.103 | 0.102 – 0.104 | conforme |
| `csharp-opt` | `csharp-single` | 1.015 | 0.971 – 1.030 | copie justifiée : copy of csharp-single; the default GC stops every thread, multi 1.06 and opt 1.05 x the single (JOURNAL.md, opt table) |
| `go-opt` | `go` | 1.004 | 0.997 – 1.008 | copie justifiée : copy of go (multi); dynamic blocks 0.98 x, sync.Pool +64 % (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.978 | 0.950 – 1.156 | copie justifiée : copy of java (multi); atomic counter of blocks 1.05 and 1.07 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 0.825 | 0.814 – 0.834 | conforme |
| `tenor-opt` | `tenor` | 0.200 | 0.184 – 0.204 | conforme |
| `zig-opt` | `zig` | 0.129 | 0.129 – 0.129 | conforme |
