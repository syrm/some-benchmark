5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 14341145890066587983).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-opt` | 2.881 | – | 2.875 | 2.883 | 3.205 | 303.6 |
| `nim-opt` | 3.999 | – | 3.976 | 4.009 | 4.237 | 159.3 |
| `nim-single` (témoin, non classé) | 4.213 | – | 4.208 | 4.217 | 4.197 | 159.0 |
| `java-single` (témoin, non classé) | 4.785 | – | 4.712 | 5.222 | 7.832 | 1211.5 |
| `java-opt` | 4.802 | – | 4.702 | 5.097 | 7.867 | 1361.7 |
| `go-opt` | 4.913 | – | 4.874 | 4.949 | 6.421 | 200.6 |
| `go-single` (témoin, non classé) | 4.918 | – | 4.895 | 4.957 | 6.485 | 202.1 |
| `tenor-opt` | 4.989 | – | 4.986 | 5.102 | 4.970 | 188.0 |
| `tenor-single` (témoin, non classé) | 4.992 | – | 4.985 | 5.034 | 4.972 | 187.9 |
| `rust-opt` | 5.791 | – | 5.748 | 5.819 | 6.090 | 199.3 |
| `rust-single` (témoin, non classé) | 6.276 | – | 6.245 | 6.289 | 6.251 | 198.7 |
| `zig-single` (témoin, non classé) | 6.411 | – | 6.393 | 6.423 | 6.386 | 234.6 |
| `c-opt` | 6.417 | – | 6.272 | 6.455 | 6.712 | 186.9 |
| `c-single` (témoin, non classé) | 6.710 | – | 6.687 | 6.741 | 6.685 | 186.5 |
| `csharp-opt` | 12.003 | – | 11.894 | 12.082 | 13.595 | 978.4 |
| `csharp-single` (témoin, non classé) | 12.016 | – | 11.980 | 12.064 | 13.626 | 970.3 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.923 | 0.920 – 0.927 | conforme |
| `c-opt` | `c-single` | 0.956 | 0.930 – 0.962 | conforme |
| `csharp-opt` | `csharp-single` | 0.999 | 0.986 – 1.006 | copie justifiée : copy of csharp-single; parallel walk 1.00 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 0.999 | 0.992 – 1.002 | copie justifiée : copy of go-single; parallel walk 0.99 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 1.004 | 0.920 – 1.078 | copie justifiée : copy of java-single; parallel walk 0.99 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.949 | 0.945 – 0.952 | conforme |
| `tenor-opt` | `tenor-single` | 0.999 | 0.999 – 1.013 | copie justifiée : copy of tenor-single; a parallel walk and regions were measured slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.449 | 0.449 – 0.451 | conforme |
