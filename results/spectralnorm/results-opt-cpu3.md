6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 12926450316019663760).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust` (témoin, non classé) | 0.921 | 0.921 – 0.922 | 0.921 | 0.922 | 2.744 | 2.5 |
| `rust-opt` | 0.921 | 0.921 – 0.922 | 0.921 | 0.922 | 2.744 | 2.5 |
| `tenor` (témoin, non classé) | 1.010 | 1.007 – 1.014 | 1.007 | 1.014 | 2.901 | 3.3 |
| `tenor-opt` | 1.010 | 1.007 – 1.013 | 1.007 | 1.013 | 2.902 | 3.3 |
| `c` (témoin, non classé) | 1.015 | 1.015 – 1.015 | 1.015 | 1.015 | 3.020 | 2.4 |
| `c-opt` | 1.015 | 1.015 – 1.015 | 1.015 | 1.015 | 3.020 | 2.5 |
| `go-opt` | 1.234 | 1.233 – 1.251 | 1.233 | 1.251 | 3.673 | 2.3 |
| `go` (témoin, non classé) | 1.234 | 1.233 – 1.235 | 1.233 | 1.235 | 3.673 | 2.3 |
| `csharp-opt` | 1.289 | 1.285 – 1.297 | 1.285 | 1.297 | 3.565 | 36.2 |
| `csharp` (témoin, non classé) | 1.289 | 1.276 – 1.291 | 1.276 | 1.291 | 3.550 | 36.1 |
| `java` (témoin, non classé) | 1.413 | 1.407 – 1.423 | 1.407 | 1.423 | 4.008 | 44.9 |
| `java-opt` | 1.415 | 1.394 – 1.418 | 1.394 | 1.418 | 4.008 | 45.0 |
| `nim-opt` | 1.986 | 1.986 – 1.987 | 1.986 | 1.987 | 5.929 | 2.6 |
| `nim` (témoin, non classé) | 1.986 | 1.986 – 1.988 | 1.986 | 1.988 | 5.929 | 2.6 |
| `tenor-single` (témoin, non classé) | 2.212 | 2.211 – 2.212 | 2.211 | 2.212 | 2.206 | 3.0 |
| `zig` (témoin, non classé) | 2.280 | 2.279 – 2.281 | 2.279 | 2.281 | 6.780 | 3.4 |
| `zig-opt` | 2.280 | 2.280 – 2.281 | 2.280 | 2.281 | 6.780 | 3.4 |
| `c-single` (témoin, non classé) | 2.731 | 2.730 – 2.731 | 2.730 | 2.731 | 2.724 | 2.3 |
| `rust-single` (témoin, non classé) | 2.731 | 2.731 – 2.734 | 2.731 | 2.734 | 2.725 | 2.2 |
| `csharp-single` (témoin, non classé) | 3.534 | 3.533 – 3.534 | 3.533 | 3.534 | 3.526 | 31.4 |
| `java-single` (témoin, non classé) | 3.547 | 3.545 – 3.614 | 3.545 | 3.614 | 3.666 | 44.0 |
| `go-single` (témoin, non classé) | 3.691 | 3.691 – 3.691 | 3.691 | 3.691 | 3.690 | 2.2 |
| `nim-single` (témoin, non classé) | 6.096 | 6.095 – 6.096 | 6.095 | 6.096 | 6.081 | 2.4 |
| `zig-single` (témoin, non classé) | 6.773 | 6.772 – 6.773 | 6.772 | 6.773 | 6.757 | 2.6 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.009 | 0.905 – 1.063 | copie justifiée : copy of rust (multi); threads created once and a Barrier 1.00 x the multi (JOURNAL.md, opt table) |
| `c-opt` | `c` | 1.044 | 0.989 – 1.070 | copie justifiée : copy of c (multi); pthread barrier and OpenMP team both 1.08 x the multi (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 1.003 | 0.995 – 1.014 | copie justifiée : copy of csharp (multi); threads created once, a Barrier and AggressiveInlining 1.02 x the multi (JOURNAL.md, opt table) |
| `go-opt` | `go` | 1.002 | 0.899 – 1.113 | copie justifiée : copy of go (multi); rows taken from an atomic counter 1.00 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 1.001 | 0.993 – 1.004 | copie justifiée : copy of java (multi); threads created once and a Phaser 0.98 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 1.007 | 0.986 – 1.025 | copie justifiée : copy of nim (multi); the standard library has no barrier (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 1.007 | 0.975 – 1.024 | copie justifiée : copy of tenor (multi); tenor.util.concurrent has no barrier, its ThreadPool was slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 1.004 | 1.003 – 1.005 | copie justifiée : copy of zig (multi); the pool of std.Io.Threaded 0.99 x the multi (JOURNAL.md, opt table) |
