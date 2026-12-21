5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 5122403536077649044).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 4.010 | – | 4.006 | 4.011 | 3.996 | 2.8 |
| `c-single` (témoin, non classé) | 4.011 | – | 4.006 | 4.012 | 3.997 | 2.9 |
| `rust-single` (témoin, non classé) | 4.191 | – | 4.188 | 4.199 | 4.176 | 2.6 |
| `rust-opt` | 4.198 | – | 4.185 | 4.204 | 4.183 | 2.6 |
| `java-single` (témoin, non classé) | 5.253 | – | 5.214 | 5.293 | 5.654 | 232.2 |
| `java-opt` | 5.267 | – | 5.213 | 5.315 | 5.732 | 232.1 |
| `go-single` (témoin, non classé) | 5.873 | – | 5.856 | 5.875 | 6.094 | 7.7 |
| `go-opt` | 5.874 | – | 5.863 | 5.879 | 6.103 | 7.7 |
| `zig-single` (témoin, non classé) | 5.939 | – | 5.938 | 5.942 | 5.918 | 3.0 |
| `zig-opt` | 5.940 | – | 5.938 | 5.952 | 5.919 | 3.0 |
| `tenor-opt` | 6.056 | – | 6.049 | 6.059 | 6.033 | 3.1 |
| `tenor-single` (témoin, non classé) | 6.056 | – | 6.051 | 6.060 | 6.034 | 3.1 |
| `csharp-opt` | 7.006 | – | 6.951 | 7.167 | 7.043 | 46.9 |
| `csharp-single` (témoin, non classé) | 7.046 | – | 6.833 | 7.669 | 7.089 | 46.9 |
| `nim-single` (témoin, non classé) | 7.654 | – | 7.650 | 7.687 | 7.628 | 4.6 |
| `nim-opt` | 7.663 | – | 7.658 | 7.675 | 7.636 | 4.6 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 1.002 | 0.999 – 1.003 | copie justifiée : copy of rust-single; sequential spigot (JOURNAL.md, opt table) |
| `c-opt` | `c-single` | 1.000 | 0.998 – 1.001 | copie justifiée : copy of c-single; sequential spigot (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp-single` | 0.994 | 0.906 – 1.049 | copie justifiée : copy of csharp-single; sequential spigot (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 1.000 | 0.998 – 1.004 | copie justifiée : copy of go-single; sequential spigot (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 1.003 | 0.985 – 1.012 | copie justifiée : copy of java-single; sequential spigot (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 1.001 | 0.997 – 1.003 | copie justifiée : copy of nim-single; sequential spigot (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor-single` | 1.000 | 0.999 – 1.001 | copie justifiée : copy of tenor-single; sequential spigot (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 1.000 | 0.999 – 1.002 | copie justifiée : copy of zig-single; sequential spigot (JOURNAL.md, opt table) |
