5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 15005027297309800027).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust` (témoin, non classé) | 0.925 | – | 0.922 | 0.928 | 2.748 | 2.5 |
| `rust-opt` | 0.925 | – | 0.922 | 0.932 | 2.749 | 2.4 |
| `tenor-opt` | 0.959 | – | 0.958 | 0.960 | 2.843 | 3.2 |
| `tenor` (témoin, non classé) | 0.959 | – | 0.958 | 0.959 | 2.843 | 3.1 |
| `c-opt` | 1.025 | – | 1.023 | 1.029 | 3.043 | 2.5 |
| `c` (témoin, non classé) | 1.025 | – | 1.024 | 1.026 | 3.041 | 2.5 |
| `go-opt` | 1.255 | – | 1.253 | 1.256 | 3.702 | 2.4 |
| `go` (témoin, non classé) | 1.255 | – | 1.254 | 1.256 | 3.706 | 2.3 |
| `csharp` (témoin, non classé) | 1.290 | – | 1.287 | 1.301 | 3.573 | 36.2 |
| `csharp-opt` | 1.298 | – | 1.273 | 1.319 | 3.570 | 36.2 |
| `java` (témoin, non classé) | 1.416 | – | 1.406 | 1.450 | 4.021 | 45.0 |
| `java-opt` | 1.425 | – | 1.400 | 1.437 | 3.994 | 45.1 |
| `nim-opt` | 1.993 | – | 1.991 | 1.996 | 5.938 | 2.6 |
| `nim` (témoin, non classé) | 1.994 | – | 1.992 | 2.005 | 5.941 | 2.7 |
| `tenor-single` (témoin, non classé) | 2.216 | – | 2.210 | 2.219 | 2.209 | 3.0 |
| `zig` (témoin, non classé) | 2.284 | – | 2.283 | 2.290 | 6.784 | 3.4 |
| `zig-opt` | 2.285 | – | 2.283 | 2.290 | 6.785 | 3.4 |
| `c-single` (témoin, non classé) | 2.735 | – | 2.734 | 2.735 | 2.727 | 2.3 |
| `rust-single` (témoin, non classé) | 2.736 | – | 2.734 | 2.740 | 2.728 | 2.2 |
| `csharp-single` (témoin, non classé) | 3.541 | – | 3.540 | 3.542 | 3.531 | 31.3 |
| `java-single` (témoin, non classé) | 3.603 | – | 3.597 | 3.624 | 3.722 | 44.1 |
| `go-single` (témoin, non classé) | 3.748 | – | 3.738 | 3.757 | 3.746 | 2.1 |
| `nim-single` (témoin, non classé) | 6.101 | – | 6.100 | 6.106 | 6.084 | 2.5 |
| `zig-single` (témoin, non classé) | 6.777 | – | 6.776 | 6.778 | 6.758 | 2.5 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.000 | 0.994 – 1.008 | copie justifiée : copy of rust (multi); threads created once and a Barrier 1.00 x the multi (JOURNAL.md, opt table) |
| `c-opt` | `c` | 1.000 | 0.997 – 1.003 | copie justifiée : copy of c (multi); pthread barrier and OpenMP team both 1.08 x the multi (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 1.006 | 0.986 – 1.022 | copie justifiée : copy of csharp (multi); threads created once, a Barrier and AggressiveInlining 1.02 x the multi (JOURNAL.md, opt table) |
| `go-opt` | `go` | 1.000 | 0.998 – 1.001 | copie justifiée : copy of go (multi); rows taken from an atomic counter 1.00 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 1.006 | 0.991 – 1.014 | copie justifiée : copy of java (multi); threads created once and a Phaser 0.98 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 1.000 | 0.995 – 1.001 | copie justifiée : copy of nim (multi); the standard library has no barrier (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 0.999 | 0.998 – 1.001 | copie justifiée : copy of tenor (multi); tenor.util.concurrent has no barrier, its ThreadPool was slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 1.001 | 0.998 – 1.003 | copie justifiée : copy of zig (multi); the pool of std.Io.Threaded 0.99 x the multi (JOURNAL.md, opt table) |
