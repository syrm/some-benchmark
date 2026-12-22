6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 1014108703283034332).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.796 | 0.792 – 0.799 | 0.792 | 0.799 | 2.157 | 48.2 |
| `rust-opt` | 0.828 | 0.826 – 0.831 | 0.826 | 0.831 | 2.221 | 42.2 |
| `c` (témoin, non classé) | 0.901 | 0.897 – 0.905 | 0.897 | 0.905 | 2.456 | 42.3 |
| `rust` (témoin, non classé) | 0.919 | 0.916 – 0.921 | 0.916 | 0.921 | 2.476 | 42.3 |
| `zig-opt` | 1.089 | 1.088 – 1.092 | 1.088 | 1.092 | 2.640 | 61.6 |
| `go-opt` | 1.236 | 1.226 – 1.243 | 1.226 | 1.243 | 2.976 | 97.1 |
| `go` (témoin, non classé) | 1.240 | 1.235 – 1.246 | 1.235 | 1.246 | 2.986 | 100.3 |
| `csharp` (témoin, non classé) | 1.369 | 1.363 – 1.372 | 1.363 | 1.372 | 3.009 | 173.9 |
| `csharp-opt` | 1.376 | 1.366 – 1.383 | 1.366 | 1.383 | 3.014 | 173.9 |
| `zig` (témoin, non classé) | 1.411 | 1.410 – 1.415 | 1.410 | 1.415 | 3.647 | 80.0 |
| `nim-opt` | 1.509 | 1.508 – 1.511 | 1.508 | 1.511 | 3.690 | 124.3 |
| `java-opt` | 1.524 | 1.505 – 1.541 | 1.505 | 1.541 | 3.742 | 169.1 |
| `c-single` (témoin, non classé) | 1.536 | 1.521 – 1.546 | 1.521 | 1.546 | 1.529 | 38.2 |
| `nim` (témoin, non classé) | 1.597 | 1.593 – 1.601 | 1.593 | 1.601 | 3.924 | 114.3 |
| `rust-single` (témoin, non classé) | 1.655 | 1.642 – 1.671 | 1.642 | 1.671 | 1.648 | 38.2 |
| `java` (témoin, non classé) | 1.660 | 1.622 – 1.738 | 1.622 | 1.738 | 3.961 | 182.9 |
| `tenor-opt` | 1.888 | 1.878 – 1.948 | 1.878 | 1.948 | 5.162 | 51.2 |
| `tenor` (témoin, non classé) | 1.935 | 1.869 – 1.963 | 1.869 | 1.963 | 5.174 | 51.4 |
| `go-single` (témoin, non classé) | 2.088 | 2.047 – 2.121 | 2.047 | 2.121 | 2.159 | 91.3 |
| `csharp-single` (témoin, non classé) | 2.121 | 2.103 – 2.145 | 2.103 | 2.145 | 2.126 | 124.7 |
| `java-single` (témoin, non classé) | 2.186 | 2.159 – 2.206 | 2.159 | 2.206 | 2.464 | 130.8 |
| `tenor-single` (témoin, non classé) | 2.223 | 2.206 – 2.246 | 2.206 | 2.246 | 2.214 | 50.5 |
| `zig-single` (témoin, non classé) | 2.388 | 2.381 – 2.407 | 2.381 | 2.407 | 2.379 | 61.3 |
| `nim-single` (témoin, non classé) | 2.820 | 2.770 – 2.849 | 2.770 | 2.849 | 2.809 | 79.0 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.901 | 0.898 – 0.904 | conforme |
| `c-opt` | `c` | 0.883 | 0.880 – 0.890 | conforme |
| `csharp-opt` | `csharp` | 1.005 | 0.999 – 1.008 | copie justifiée : copy of csharp (multi); blocks taken one by one 1.00 x the multi, AggressiveInlining -0.4 % (JOURNAL.md, opt table) |
| `go-opt` | `go` | 0.997 | 0.990 – 1.004 | copie justifiée : copy of go (multi); blocks taken one by one 0.99 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.918 | 0.883 – 0.939 | conforme |
| `nim-opt` | `nim` | 0.945 | 0.942 – 0.948 | conforme |
| `tenor-opt` | `tenor` | 0.976 | 0.961 – 1.009 | copie justifiée : copy of tenor (multi); blocks taken one by one 1.00 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.772 | 0.769 – 0.773 | conforme |
