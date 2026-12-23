6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 7002778205980584633).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 0.921 | 0.920 – 0.921 | 0.920 | 0.921 | 2.744 | 2.4 |
| `rust` (témoin, non classé) | 0.921 | 0.921 – 0.927 | 0.921 | 0.927 | 2.744 | 2.5 |
| `tenor` (témoin, non classé) | 1.010 | 1.008 – 1.012 | 1.008 | 1.012 | 2.902 | 3.3 |
| `tenor-opt` | 1.011 | 1.009 – 1.011 | 1.009 | 1.011 | 2.902 | 3.3 |
| `c` (témoin, non classé) | 1.014 | 1.014 – 1.015 | 1.014 | 1.015 | 3.020 | 2.4 |
| `c-opt` | 1.015 | 1.014 – 1.015 | 1.014 | 1.015 | 3.021 | 2.5 |
| `go-opt` | 1.238 | 1.232 – 1.245 | 1.232 | 1.245 | 3.679 | 2.5 |
| `go` (témoin, non classé) | 1.240 | 1.233 – 1.252 | 1.233 | 1.252 | 3.682 | 2.3 |
| `csharp-opt` | 1.291 | 1.284 – 1.303 | 1.284 | 1.303 | 3.549 | 36.1 |
| `csharp` (témoin, non classé) | 1.291 | 1.268 – 1.303 | 1.268 | 1.303 | 3.559 | 36.0 |
| `java-opt` | 1.412 | 1.396 – 1.421 | 1.396 | 1.421 | 4.010 | 45.0 |
| `java` (témoin, non classé) | 1.413 | 1.401 – 1.444 | 1.401 | 1.444 | 4.012 | 45.0 |
| `nim-opt` | 1.986 | 1.985 – 1.986 | 1.985 | 1.986 | 5.929 | 2.6 |
| `nim` (témoin, non classé) | 1.986 | 1.985 – 1.986 | 1.985 | 1.986 | 5.929 | 2.6 |
| `tenor-single` (témoin, non classé) | 2.211 | 2.210 – 2.223 | 2.210 | 2.223 | 2.206 | 2.9 |
| `zig-opt` | 2.279 | 2.279 – 2.280 | 2.279 | 2.280 | 6.780 | 3.4 |
| `zig` (témoin, non classé) | 2.280 | 2.279 – 2.280 | 2.279 | 2.280 | 6.780 | 3.3 |
| `c-single` (témoin, non classé) | 2.730 | 2.729 – 2.730 | 2.729 | 2.730 | 2.723 | 2.3 |
| `rust-single` (témoin, non classé) | 2.732 | 2.731 – 2.733 | 2.731 | 2.733 | 2.725 | 2.2 |
| `csharp-single` (témoin, non classé) | 3.534 | 3.533 – 3.539 | 3.533 | 3.539 | 3.526 | 31.4 |
| `java-single` (témoin, non classé) | 3.546 | 3.543 – 3.547 | 3.543 | 3.547 | 3.666 | 44.1 |
| `go-single` (témoin, non classé) | 3.691 | 3.691 – 3.691 | 3.691 | 3.691 | 3.690 | 2.2 |
| `nim-single` (témoin, non classé) | 6.095 | 6.095 – 6.095 | 6.095 | 6.095 | 6.081 | 2.4 |
| `zig-single` (témoin, non classé) | 6.772 | 6.771 – 6.772 | 6.771 | 6.772 | 6.756 | 2.5 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.985 | 0.929 – 1.055 | copie justifiée : copy of rust (multi); threads created once and a Barrier 1.00 x the multi (JOURNAL.md, opt table) |
| `c-opt` | `c` | 1.039 | 0.982 – 1.072 | copie justifiée : copy of c (multi); pthread barrier and OpenMP team both 1.08 x the multi (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 1.001 | 0.991 – 1.011 | copie justifiée : copy of csharp (multi); threads created once, a Barrier and AggressiveInlining 1.02 x the multi (JOURNAL.md, opt table) |
| `go-opt` | `go` | 1.049 | 0.940 – 1.111 | copie justifiée : copy of go (multi); rows taken from an atomic counter 1.00 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 1.001 | 0.988 – 1.006 | copie justifiée : copy of java (multi); threads created once and a Phaser 0.98 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 0.991 | 0.963 – 1.013 | copie justifiée : copy of nim (multi); the standard library has no barrier (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 1.005 | 0.991 – 1.017 | copie justifiée : copy of tenor (multi); tenor.util.concurrent has no barrier, its ThreadPool was slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 1.014 | 1.002 – 1.025 | copie justifiée : copy of zig (multi); the pool of std.Io.Threaded 0.99 x the multi (JOURNAL.md, opt table) |
