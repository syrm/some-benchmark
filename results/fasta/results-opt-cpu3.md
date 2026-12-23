6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 7503887519263891597).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 1.008 | 1.006 – 1.014 | 1.006 | 1.014 | 2.527 | 3.3 |
| `go-opt` | 1.015 | 1.009 – 1.018 | 1.009 | 1.018 | 2.554 | 4.7 |
| `c-opt` | 1.024 | 1.022 – 1.026 | 1.022 | 1.026 | 2.582 | 3.2 |
| `zig-opt` | 1.101 | 1.099 – 1.106 | 1.099 | 1.106 | 2.669 | 4.0 |
| `tenor` (témoin, non classé) | 1.121 | 1.119 – 1.124 | 1.119 | 1.124 | 1.813 | 19.6 |
| `tenor-single` (témoin, non classé) | 1.171 | 1.169 – 1.172 | 1.169 | 1.172 | 1.167 | 2.7 |
| `tenor-opt` | 1.172 | 1.171 – 1.173 | 1.171 | 1.173 | 1.168 | 2.7 |
| `java-opt` | 1.174 | 1.161 – 1.183 | 1.161 | 1.183 | 2.921 | 45.7 |
| `rust` (témoin, non classé) | 1.219 | 1.217 – 1.225 | 1.217 | 1.225 | 2.336 | 10.8 |
| `zig` (témoin, non classé) | 1.253 | 1.252 – 1.253 | 1.252 | 1.253 | 2.370 | 11.7 |
| `c` (témoin, non classé) | 1.263 | 1.263 – 1.265 | 1.263 | 1.265 | 2.424 | 10.7 |
| `csharp-opt` | 1.322 | 1.268 – 1.339 | 1.268 | 1.339 | 3.417 | 39.1 |
| `nim-opt` | 1.424 | 1.423 – 1.430 | 1.423 | 1.430 | 3.618 | 3.5 |
| `go` (témoin, non classé) | 1.425 | 1.424 – 1.428 | 1.424 | 1.428 | 2.525 | 18.8 |
| `nim` (témoin, non classé) | 1.584 | 1.583 – 1.584 | 1.583 | 1.584 | 3.409 | 11.1 |
| `java` (témoin, non classé) | 1.692 | 1.685 – 1.710 | 1.685 | 1.710 | 3.159 | 59.1 |
| `csharp` (témoin, non classé) | 1.837 | 1.815 – 1.885 | 1.815 | 1.885 | 3.181 | 54.8 |
| `zig-single` (témoin, non classé) | 2.363 | 2.361 – 2.365 | 2.361 | 2.365 | 2.356 | 2.2 |
| `rust-single` (témoin, non classé) | 2.481 | 2.478 – 2.486 | 2.478 | 2.486 | 2.474 | 2.2 |
| `nim-single` (témoin, non classé) | 2.539 | 2.529 – 2.544 | 2.529 | 2.544 | 2.532 | 2.2 |
| `c-single` (témoin, non classé) | 2.578 | 2.575 – 2.579 | 2.575 | 2.579 | 2.570 | 2.1 |
| `go-single` (témoin, non classé) | 2.706 | 2.704 – 2.708 | 2.704 | 2.708 | 2.706 | 2.1 |
| `java-single` (témoin, non classé) | 3.216 | 3.022 – 3.371 | 3.022 | 3.371 | 3.307 | 40.9 |
| `csharp-single` (témoin, non classé) | 3.352 | 3.350 – 3.355 | 3.350 | 3.355 | 3.379 | 32.9 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.618 | 0.610 – 0.634 | conforme |
| `c-opt` | `c-single` | 0.609 | 0.591 – 0.621 | conforme |
| `csharp-opt` | `csharp` | 0.514 | 0.464 – 0.527 | conforme |
| `go-opt` | `go-single` | 0.838 | 0.829 – 0.851 | conforme |
| `java-opt` | `java` | 0.536 | 0.532 – 0.542 | conforme |
| `nim-opt` | `nim-single` | 0.920 | 0.896 – 0.946 | conforme |
| `tenor-opt` | `tenor-single` | 1.026 | 0.994 – 1.064 | copie justifiée : copy of tenor-single; the pipeline of blocks took 1.21 to 2.5 x the memory × time of the single, from 1024 down to 128 lines (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.856 | 0.836 – 0.879 | conforme |
