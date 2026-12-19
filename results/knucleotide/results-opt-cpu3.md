5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 7943708987121903957).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.795 | – | 0.790 | 0.799 | 2.160 | 48.1 |
| `rust-opt` | 0.830 | – | 0.828 | 0.831 | 2.224 | 42.2 |
| `c` (témoin, non classé) | 0.900 | – | 0.898 | 0.903 | 2.453 | 42.3 |
| `rust` (témoin, non classé) | 0.919 | – | 0.918 | 0.920 | 2.478 | 42.3 |
| `zig-opt` | 1.067 | – | 1.065 | 1.073 | 2.628 | 85.8 |
| `go` (témoin, non classé) | 1.231 | – | 1.226 | 1.243 | 2.976 | 96.4 |
| `go-opt` | 1.232 | – | 1.223 | 1.234 | 2.970 | 96.5 |
| `csharp-opt` | 1.363 | – | 1.361 | 1.401 | 3.007 | 173.9 |
| `csharp` (témoin, non classé) | 1.370 | – | 1.364 | 1.376 | 3.013 | 173.8 |
| `zig` (témoin, non classé) | 1.412 | – | 1.406 | 1.413 | 3.642 | 80.0 |
| `java-opt` | 1.500 | – | 1.497 | 1.560 | 3.693 | 182.8 |
| `nim-opt` | 1.513 | – | 1.510 | 1.514 | 3.694 | 129.8 |
| `c-single` (témoin, non classé) | 1.537 | – | 1.522 | 1.554 | 1.531 | 38.1 |
| `nim` (témoin, non classé) | 1.601 | – | 1.599 | 1.604 | 3.925 | 115.2 |
| `rust-single` (témoin, non classé) | 1.640 | – | 1.633 | 1.661 | 1.633 | 38.3 |
| `java` (témoin, non classé) | 1.672 | – | 1.600 | 1.929 | 3.981 | 182.4 |
| `tenor-opt` | 1.894 | – | 1.891 | 1.897 | 5.203 | 51.3 |
| `tenor` (témoin, non classé) | 1.897 | – | 1.895 | 1.915 | 5.205 | 51.3 |
| `go-single` (témoin, non classé) | 2.071 | – | 2.066 | 2.095 | 2.137 | 91.2 |
| `csharp-single` (témoin, non classé) | 2.111 | – | 2.094 | 2.128 | 2.114 | 124.6 |
| `java-single` (témoin, non classé) | 2.181 | – | 2.167 | 2.217 | 2.468 | 130.7 |
| `tenor-single` (témoin, non classé) | 2.306 | – | 2.297 | 2.339 | 2.297 | 50.5 |
| `zig-single` (témoin, non classé) | 2.405 | – | 2.394 | 2.434 | 2.396 | 61.3 |
| `nim-single` (témoin, non classé) | 2.817 | – | 2.754 | 2.837 | 2.806 | 77.3 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.903 | 0.902 – 0.904 | conforme |
| `c-opt` | `c` | 0.883 | 0.878 – 0.890 | conforme |
| `csharp-opt` | `csharp` | 0.996 | 0.991 – 1.022 | copie justifiée : copy of csharp (multi); blocks taken one by one 1.00 x the multi, AggressiveInlining -0.4 % (JOURNAL.md, opt table) |
| `go-opt` | `go` | 1.000 | 0.985 – 1.003 | copie justifiée : copy of go (multi); blocks taken one by one 0.99 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.897 | 0.795 – 0.974 | conforme |
| `nim-opt` | `nim` | 0.945 | 0.942 – 0.946 | conforme |
| `tenor-opt` | `tenor` | 0.999 | 0.990 – 1.001 | copie justifiée : copy of tenor (multi); blocks taken one by one 1.00 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.756 | 0.754 – 0.760 | conforme |
