6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 3583126879361899393).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 4.011 | 4.010 – 4.038 | 4.010 | 4.038 | 3.997 | 2.8 |
| `c-single` (témoin, non classé) | 4.014 | 4.012 – 4.023 | 4.012 | 4.023 | 3.999 | 2.9 |
| `rust-opt` | 4.049 | 4.043 – 4.092 | 4.043 | 4.092 | 4.035 | 2.6 |
| `rust-single` (témoin, non classé) | 4.193 | 4.190 – 4.209 | 4.190 | 4.209 | 4.178 | 2.6 |
| `zig-opt` | 5.182 | 5.180 – 5.186 | 5.180 | 5.186 | 5.164 | 2.9 |
| `java-single` (témoin, non classé) | 5.242 | 5.205 – 5.256 | 5.205 | 5.256 | 5.673 | 232.1 |
| `java-opt` | 5.247 | 5.233 – 5.306 | 5.233 | 5.306 | 5.690 | 232.1 |
| `go-opt` | 5.874 | 5.863 – 5.876 | 5.863 | 5.876 | 6.097 | 7.9 |
| `go-single` (témoin, non classé) | 5.876 | 5.871 – 5.876 | 5.871 | 5.876 | 6.100 | 7.7 |
| `zig-single` (témoin, non classé) | 5.940 | 5.939 – 5.946 | 5.939 | 5.946 | 5.919 | 3.0 |
| `tenor-single` (témoin, non classé) | 6.881 | 6.875 – 6.898 | 6.875 | 6.898 | 6.856 | 3.1 |
| `tenor-opt` | 6.883 | 6.879 – 6.892 | 6.879 | 6.892 | 6.859 | 3.2 |
| `csharp-single` (témoin, non classé) | 6.944 | 6.833 – 7.034 | 6.833 | 7.034 | 6.987 | 46.9 |
| `csharp-opt` | 6.945 | 6.829 – 7.161 | 6.829 | 7.161 | 6.982 | 46.8 |
| `nim-opt` | 7.652 | 7.638 – 7.678 | 7.638 | 7.678 | 7.626 | 4.6 |
| `nim-single` (témoin, non classé) | 7.660 | 7.642 – 7.678 | 7.642 | 7.678 | 7.634 | 4.6 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.973 | 0.950 – 1.000 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `c-opt` | `c-single` | 0.981 | 0.955 – 1.046 | copie justifiée : copy of c-single; always_inline on mul_from (family 4) 0.98 x the single, interval up to 1.01, bench of v1.10 (JOURNAL.md, pidigits) |
| `csharp-opt` | `csharp-single` | 0.995 | 0.971 – 1.041 | copie justifiée : copy of csharp-single; sequential spigot, AggressiveInlining on MulFrom 1.01 x (JOURNAL.md, opt table, pidigits) |
| `go-opt` | `go-single` | 1.019 | 0.978 – 1.042 | copie justifiée : copy of go-single; sequential spigot (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 1.000 | 0.998 – 1.006 | copie justifiée : copy of java-single; sequential spigot (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 1.003 | 0.989 – 1.010 | copie justifiée : copy of nim-single; sequential spigot, {.inline.} on mulFrom 1.04 x (JOURNAL.md, opt table, pidigits) |
| `tenor-opt` | `tenor-single` | 1.006 | 0.965 – 1.034 | copie justifiée : copy of tenor-single; sequential spigot (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.838 | 0.838 – 0.857 | conforme |
