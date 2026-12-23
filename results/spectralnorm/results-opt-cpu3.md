6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 6564552726963021285).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust` (témoin, non classé) | 0.924 | 0.922 – 0.941 | 0.922 | 0.941 | 2.747 | 2.5 |
| `rust-opt` | 0.924 | 0.924 – 0.927 | 0.924 | 0.927 | 2.748 | 2.5 |
| `tenor-opt` | 1.005 | 1.001 – 1.007 | 1.001 | 1.007 | 2.905 | 3.3 |
| `tenor` (témoin, non classé) | 1.007 | 1.003 – 1.010 | 1.003 | 1.010 | 2.905 | 3.3 |
| `c-opt` | 1.025 | 1.024 – 1.026 | 1.024 | 1.026 | 3.041 | 2.4 |
| `c` (témoin, non classé) | 1.026 | 1.026 – 1.029 | 1.026 | 1.029 | 3.046 | 2.4 |
| `go` (témoin, non classé) | 1.254 | 1.249 – 1.257 | 1.249 | 1.257 | 3.701 | 2.3 |
| `go-opt` | 1.255 | 1.253 – 1.261 | 1.253 | 1.261 | 3.703 | 2.3 |
| `csharp-opt` | 1.274 | 1.269 – 1.296 | 1.269 | 1.296 | 3.542 | 36.1 |
| `csharp` (témoin, non classé) | 1.288 | 1.279 – 1.296 | 1.279 | 1.296 | 3.550 | 36.2 |
| `java-opt` | 1.418 | 1.402 – 1.444 | 1.402 | 1.444 | 4.022 | 45.0 |
| `java` (témoin, non classé) | 1.422 | 1.406 – 1.435 | 1.406 | 1.435 | 4.025 | 45.0 |
| `nim` (témoin, non classé) | 1.993 | 1.991 – 1.997 | 1.991 | 1.997 | 5.939 | 2.6 |
| `nim-opt` | 1.994 | 1.991 – 1.995 | 1.991 | 1.995 | 5.941 | 2.7 |
| `tenor-single` (témoin, non classé) | 2.224 | 2.220 – 2.227 | 2.220 | 2.227 | 2.217 | 2.9 |
| `zig` (témoin, non classé) | 2.285 | 2.283 – 2.292 | 2.283 | 2.292 | 6.786 | 3.4 |
| `zig-opt` | 2.286 | 2.282 – 2.290 | 2.282 | 2.290 | 6.786 | 3.4 |
| `c-single` (témoin, non classé) | 2.735 | 2.733 – 2.740 | 2.733 | 2.740 | 2.726 | 2.3 |
| `rust-single` (témoin, non classé) | 2.736 | 2.734 – 2.740 | 2.734 | 2.740 | 2.727 | 2.3 |
| `csharp-single` (témoin, non classé) | 3.540 | 3.539 – 3.546 | 3.539 | 3.546 | 3.531 | 31.4 |
| `java-single` (témoin, non classé) | 3.602 | 3.592 – 3.618 | 3.592 | 3.618 | 3.720 | 44.1 |
| `go-single` (témoin, non classé) | 3.744 | 3.736 – 3.752 | 3.736 | 3.752 | 3.742 | 2.2 |
| `nim-single` (témoin, non classé) | 6.101 | 6.100 – 6.101 | 6.100 | 6.101 | 6.084 | 2.4 |
| `zig-single` (témoin, non classé) | 6.778 | 6.777 – 6.786 | 6.777 | 6.786 | 6.759 | 2.5 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.005 | 0.969 – 1.044 | copie justifiée : copy of rust (multi); threads created once and a Barrier 1.00 x the multi (JOURNAL.md, opt table) |
| `c-opt` | `c` | 1.008 | 0.950 – 1.044 | copie justifiée : copy of c (multi); pthread barrier and OpenMP team both 1.08 x the multi (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 0.990 | 0.986 – 1.012 | copie justifiée : copy of csharp (multi); threads created once, a Barrier and AggressiveInlining 1.02 x the multi (JOURNAL.md, opt table) |
| `go-opt` | `go` | 0.998 | 0.907 – 1.000 | copie justifiée : copy of go (multi); rows taken from an atomic counter 1.00 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.995 | 0.978 – 1.023 | copie justifiée : copy of java (multi); threads created once and a Phaser 0.98 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 1.014 | 0.973 – 1.053 | copie justifiée : copy of nim (multi); the standard library has no barrier (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 0.983 | 0.952 – 1.020 | copie justifiée : copy of tenor (multi); tenor.util.concurrent has no barrier, its ThreadPool was slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 1.007 | 1.002 – 1.023 | copie justifiée : copy of zig (multi); the pool of std.Io.Threaded 0.99 x the multi (JOURNAL.md, opt table) |
