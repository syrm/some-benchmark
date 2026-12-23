6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 6239177032585600035).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 4.201 | 4.194 – 4.208 | 4.194 | 4.208 | 4.188 | 2.7 |
| `c-opt` | 4.228 | 4.014 – 4.238 | 4.014 | 4.238 | 4.215 | 2.9 |
| `c-single` (témoin, non classé) | 4.232 | 4.223 – 4.243 | 4.223 | 4.243 | 4.219 | 2.9 |
| `rust-single` (témoin, non classé) | 4.383 | 4.377 – 4.401 | 4.377 | 4.401 | 4.368 | 2.6 |
| `java-opt` | 5.350 | 5.332 – 5.371 | 5.332 | 5.371 | 5.792 | 232.3 |
| `java-single` (témoin, non classé) | 5.366 | 5.307 – 5.415 | 5.307 | 5.415 | 5.839 | 232.2 |
| `zig-opt` | 5.377 | 5.370 – 5.387 | 5.370 | 5.387 | 5.361 | 2.9 |
| `go-opt` | 5.875 | 5.870 – 5.891 | 5.870 | 5.891 | 6.098 | 7.8 |
| `go-single` (témoin, non classé) | 5.879 | 5.869 – 5.894 | 5.869 | 5.894 | 6.103 | 7.8 |
| `zig-single` (témoin, non classé) | 6.113 | 6.107 – 6.120 | 6.107 | 6.120 | 6.095 | 3.0 |
| `csharp-single` (témoin, non classé) | 7.009 | 6.886 – 7.333 | 6.886 | 7.333 | 7.053 | 46.8 |
| `tenor-single` (témoin, non classé) | 7.049 | 7.044 – 7.055 | 7.044 | 7.055 | 7.027 | 3.3 |
| `tenor-opt` | 7.053 | 7.041 – 7.069 | 7.041 | 7.069 | 7.031 | 3.2 |
| `csharp-opt` | 7.113 | 6.844 – 7.249 | 6.844 | 7.249 | 7.155 | 46.8 |
| `nim-single` (témoin, non classé) | 7.707 | 7.639 – 7.711 | 7.639 | 7.711 | 7.683 | 4.6 |
| `nim-opt` | 7.709 | 7.691 – 7.719 | 7.691 | 7.719 | 7.685 | 4.6 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.986 | 0.938 – 0.998 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `c-opt` | `c-single` | 0.979 | 0.961 – 1.007 | copie justifiée : copy of c-single; always_inline on mul_from (family 4) 0.98 x the single, interval up to 1.01, bench of v1.10 (JOURNAL.md, pidigits) |
| `csharp-opt` | `csharp-single` | 1.017 | 0.974 – 1.039 | copie justifiée : copy of csharp-single; sequential spigot, AggressiveInlining on MulFrom 1.01 x (JOURNAL.md, opt table, pidigits) |
| `go-opt` | `go-single` | 0.992 | 0.875 – 1.028 | copie justifiée : copy of go-single; sequential spigot (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.998 | 0.990 – 1.006 | copie justifiée : copy of java-single; sequential spigot (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 1.001 | 0.974 – 1.004 | copie justifiée : copy of nim-single; sequential spigot, {.inline.} on mulFrom 1.04 x (JOURNAL.md, opt table, pidigits) |
| `tenor-opt` | `tenor-single` | 0.989 | 0.948 – 1.011 | copie justifiée : copy of tenor-single; sequential spigot (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.846 | 0.844 – 0.863 | conforme |
