6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 1251346412264407168).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 4.199 | 4.193 – 4.209 | 4.193 | 4.209 | 4.186 | 2.7 |
| `c-single` (témoin, non classé) | 4.226 | 4.224 – 4.231 | 4.224 | 4.231 | 4.214 | 2.9 |
| `c-opt` | 4.229 | 4.003 – 4.239 | 4.003 | 4.239 | 4.216 | 2.9 |
| `rust-single` (témoin, non classé) | 4.379 | 4.373 – 4.388 | 4.373 | 4.388 | 4.367 | 2.6 |
| `java-opt` | 5.345 | 5.283 – 5.373 | 5.283 | 5.373 | 5.780 | 232.1 |
| `java-single` (témoin, non classé) | 5.348 | 5.316 – 5.422 | 5.316 | 5.422 | 5.792 | 232.2 |
| `zig-opt` | 5.383 | 5.372 – 5.388 | 5.372 | 5.388 | 5.367 | 2.9 |
| `go-single` (témoin, non classé) | 5.883 | 5.877 – 5.887 | 5.877 | 5.887 | 6.105 | 7.8 |
| `go-opt` | 5.883 | 5.866 – 5.934 | 5.866 | 5.934 | 6.108 | 8.0 |
| `zig-single` (témoin, non classé) | 6.111 | 6.108 – 6.127 | 6.108 | 6.127 | 6.093 | 3.0 |
| `csharp-opt` | 7.000 | 6.873 – 7.110 | 6.873 | 7.110 | 7.045 | 46.8 |
| `tenor-single` (témoin, non classé) | 7.051 | 7.047 – 7.057 | 7.047 | 7.057 | 7.030 | 3.2 |
| `tenor-opt` | 7.051 | 7.044 – 7.062 | 7.044 | 7.062 | 7.029 | 3.2 |
| `csharp-single` (témoin, non classé) | 7.100 | 6.892 – 7.254 | 6.892 | 7.254 | 7.141 | 46.8 |
| `nim-single` (témoin, non classé) | 7.705 | 7.642 – 7.721 | 7.642 | 7.721 | 7.681 | 4.6 |
| `nim-opt` | 7.716 | 7.695 – 7.730 | 7.695 | 7.730 | 7.692 | 4.6 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.987 | 0.959 – 0.990 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `c-opt` | `c-single` | 1.001 | 0.992 – 1.042 | copie justifiée : copy of c-single; always_inline on mul_from (family 4) 0.98 x the single, interval up to 1.01, bench of v1.10 (JOURNAL.md, pidigits) |
| `csharp-opt` | `csharp-single` | 0.992 | 0.952 – 1.013 | copie justifiée : copy of csharp-single; sequential spigot, AggressiveInlining on MulFrom 1.01 x (JOURNAL.md, opt table, pidigits) |
| `go-opt` | `go-single` | 1.023 | 0.992 – 1.080 | copie justifiée : copy of go-single; sequential spigot (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.999 | 0.980 – 1.009 | copie justifiée : copy of java-single; sequential spigot (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 1.002 | 0.993 – 1.031 | copie justifiée : copy of nim-single; sequential spigot, {.inline.} on mulFrom 1.04 x (JOURNAL.md, opt table, pidigits) |
| `tenor-opt` | `tenor-single` | 1.001 | 0.956 – 1.043 | copie justifiée : copy of tenor-single; sequential spigot (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.846 | 0.843 – 0.847 | conforme |
