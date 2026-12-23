6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 12195753552157087298).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-opt` | 2.882 | 2.866 – 2.894 | 2.866 | 2.894 | 3.213 | 303.6 |
| `nim-opt` | 3.982 | 3.968 – 3.996 | 3.968 | 3.996 | 4.216 | 159.2 |
| `nim-single` (témoin, non classé) | 4.214 | 4.196 – 4.237 | 4.196 | 4.237 | 4.199 | 159.0 |
| `go-single` (témoin, non classé) | 4.902 | 4.869 – 4.958 | 4.869 | 4.958 | 6.516 | 199.0 |
| `go-opt` | 4.905 | 4.882 – 4.952 | 4.882 | 4.952 | 6.440 | 198.0 |
| `java-opt` | 4.960 | 4.780 – 5.114 | 4.780 | 5.114 | 7.793 | 1329.2 |
| `java-single` (témoin, non classé) | 4.989 | 4.884 – 5.144 | 4.884 | 5.144 | 8.207 | 1229.9 |
| `tenor-opt` | 5.278 | 5.272 – 5.302 | 5.272 | 5.302 | 5.257 | 157.7 |
| `tenor-single` (témoin, non classé) | 5.298 | 5.269 – 5.301 | 5.269 | 5.301 | 5.277 | 157.8 |
| `rust-opt` | 5.741 | 5.677 – 5.873 | 5.677 | 5.873 | 6.041 | 199.3 |
| `rust-single` (témoin, non classé) | 6.282 | 6.263 – 6.312 | 6.263 | 6.312 | 6.259 | 198.7 |
| `c-opt` | 6.393 | 6.320 – 6.472 | 6.320 | 6.472 | 6.683 | 186.9 |
| `zig-single` (témoin, non classé) | 6.415 | 6.399 – 6.443 | 6.399 | 6.443 | 6.392 | 234.6 |
| `c-single` (témoin, non classé) | 6.706 | 6.667 – 6.722 | 6.667 | 6.722 | 6.681 | 186.4 |
| `csharp-single` (témoin, non classé) | 12.056 | 11.906 – 12.081 | 11.906 | 12.081 | 13.596 | 878.9 |
| `csharp-opt` | 12.115 | 12.030 – 12.174 | 12.030 | 12.174 | 13.612 | 434.6 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.916 | 0.904 – 0.933 | conforme |
| `c-opt` | `c-single` | 0.956 | 0.947 – 0.964 | conforme |
| `csharp-opt` | `csharp-single` | 0.498 | 0.421 – 0.525 | conforme |
| `go-opt` | `go-single` | 0.999 | 0.923 – 1.029 | copie justifiée : copy of go-single; parallel walk 0.99 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 1.066 | 0.984 – 1.173 | copie justifiée : copy of java-single; tree let go once walked (family 8) 1.00 x, parallel walk 0.99 x the single, bench of v1.10 (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.946 | 0.943 – 0.953 | conforme |
| `tenor-opt` | `tenor-single` | 0.996 | 0.995 – 1.001 | copie justifiée : copy of tenor-single; a parallel walk and regions were measured slower, the tree let go once walked (family 8) 0.999 x the single (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.581 | 0.578 – 0.583 | conforme |
