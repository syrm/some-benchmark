6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 13955841945347472005).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-opt` | 2.887 | 2.880 – 2.899 | 2.880 | 2.899 | 3.252 | 303.6 |
| `nim-opt` | 4.001 | 3.988 – 4.007 | 3.988 | 4.007 | 4.258 | 159.3 |
| `nim-single` (témoin, non classé) | 4.276 | 4.266 – 4.278 | 4.266 | 4.278 | 4.263 | 159.0 |
| `go-opt` | 4.924 | 4.884 – 4.946 | 4.884 | 4.946 | 6.521 | 192.1 |
| `go-single` (témoin, non classé) | 4.927 | 4.895 – 4.952 | 4.895 | 4.952 | 6.496 | 202.6 |
| `java-single` (témoin, non classé) | 4.992 | 4.960 – 5.337 | 4.960 | 5.337 | 7.644 | 1372.7 |
| `java-opt` | 5.022 | 4.969 – 5.298 | 4.969 | 5.298 | 7.289 | 1377.9 |
| `tenor-opt` | 5.480 | 5.279 – 5.489 | 5.279 | 5.489 | 5.462 | 157.8 |
| `tenor-single` (témoin, non classé) | 5.496 | 5.476 – 5.512 | 5.476 | 5.512 | 5.477 | 157.7 |
| `rust-opt` | 6.015 | 6.005 – 6.046 | 6.005 | 6.046 | 6.363 | 199.2 |
| `c-opt` | 6.591 | 6.576 – 6.620 | 6.576 | 6.620 | 6.942 | 186.9 |
| `rust-single` (témoin, non classé) | 6.747 | 6.689 – 6.774 | 6.689 | 6.774 | 6.726 | 198.7 |
| `zig-single` (témoin, non classé) | 6.906 | 6.868 – 6.955 | 6.868 | 6.955 | 6.884 | 234.6 |
| `c-single` (témoin, non classé) | 7.194 | 7.113 – 7.265 | 7.113 | 7.265 | 7.171 | 186.4 |
| `csharp-opt` | 12.311 | 12.187 – 12.616 | 12.187 | 12.616 | 13.992 | 446.1 |
| `csharp-single` (témoin, non classé) | 12.379 | 12.186 – 12.480 | 12.186 | 12.480 | 14.029 | 990.2 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.894 | 0.890 – 0.905 | conforme |
| `c-opt` | `c-single` | 0.919 | 0.914 – 0.924 | conforme |
| `csharp-opt` | `csharp-single` | 0.450 | 0.435 – 0.522 | conforme |
| `go-opt` | `go-single` | 0.951 | 0.896 – 1.006 | copie justifiée : copy of go-single; parallel walk 0.99 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.997 | 0.880 – 1.113 | copie justifiée : copy of java-single; tree let go once walked (family 8) 1.00 x, parallel walk 0.99 x the single, bench of v1.10 (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.937 | 0.935 – 0.939 | conforme |
| `tenor-opt` | `tenor-single` | 0.997 | 0.960 – 1.000 | copie justifiée : copy of tenor-single; a parallel walk and regions were measured slower, the tree let go once walked (family 8) 0.999 x the single (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.541 | 0.538 – 0.543 | conforme |
