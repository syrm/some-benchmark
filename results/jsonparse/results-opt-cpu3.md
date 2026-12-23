6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 11029061127748814673).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-opt` | 2.892 | 2.886 – 2.905 | 2.886 | 2.905 | 3.255 | 303.5 |
| `nim-opt` | 4.008 | 3.994 – 4.012 | 3.994 | 4.012 | 4.266 | 159.3 |
| `nim-single` (témoin, non classé) | 4.291 | 4.268 – 4.322 | 4.268 | 4.322 | 4.278 | 159.0 |
| `go-single` (témoin, non classé) | 4.921 | 4.881 – 4.966 | 4.881 | 4.966 | 6.513 | 203.3 |
| `go-opt` | 4.934 | 4.913 – 4.972 | 4.913 | 4.972 | 6.527 | 200.1 |
| `java-single` (témoin, non classé) | 5.013 | 5.001 – 5.160 | 5.001 | 5.160 | 7.249 | 1381.0 |
| `java-opt` | 5.136 | 5.018 – 5.262 | 5.018 | 5.262 | 8.120 | 1264.5 |
| `tenor-opt` | 5.480 | 5.470 – 5.497 | 5.470 | 5.497 | 5.462 | 157.8 |
| `tenor-single` (témoin, non classé) | 5.488 | 5.476 – 5.513 | 5.476 | 5.513 | 5.470 | 157.8 |
| `rust-opt` | 6.016 | 5.975 – 6.028 | 5.975 | 6.028 | 6.362 | 199.3 |
| `c-opt` | 6.581 | 6.574 – 6.827 | 6.574 | 6.827 | 6.934 | 186.9 |
| `rust-single` (témoin, non classé) | 6.733 | 6.674 – 6.805 | 6.674 | 6.805 | 6.712 | 198.7 |
| `zig-single` (témoin, non classé) | 6.934 | 6.906 – 6.961 | 6.906 | 6.961 | 6.913 | 234.6 |
| `c-single` (témoin, non classé) | 7.196 | 7.127 – 7.214 | 7.127 | 7.214 | 7.174 | 186.4 |
| `csharp-single` (témoin, non classé) | 12.308 | 12.271 – 12.368 | 12.271 | 12.368 | 13.922 | 985.4 |
| `csharp-opt` | 12.528 | 12.207 – 12.723 | 12.207 | 12.723 | 14.269 | 427.4 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.896 | 0.888 – 0.901 | conforme |
| `c-opt` | `c-single` | 0.917 | 0.916 – 0.939 | conforme |
| `csharp-opt` | `csharp-single` | 0.443 | 0.434 – 0.458 | conforme |
| `go-opt` | `go-single` | 0.987 | 0.958 – 1.082 | copie justifiée : copy of go-single; parallel walk 0.99 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.952 | 0.901 – 1.107 | copie justifiée : copy of java-single; tree let go once walked (family 8) 1.00 x, parallel walk 0.99 x the single, bench of v1.10 (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.936 | 0.931 – 0.941 | conforme |
| `tenor-opt` | `tenor-single` | 0.999 | 0.997 – 1.000 | copie justifiée : copy of tenor-single; a parallel walk and regions were measured slower, the tree let go once walked (family 8) 0.999 x the single (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.540 | 0.536 – 0.542 | conforme |
