6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 18022538943300380934).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 1.009 | 1.007 – 1.012 | 1.007 | 1.012 | 2.525 | 3.3 |
| `go-opt` | 1.017 | 1.012 – 1.019 | 1.012 | 1.019 | 2.556 | 4.7 |
| `c-opt` | 1.024 | 1.021 – 1.027 | 1.021 | 1.027 | 2.582 | 3.2 |
| `zig-opt` | 1.100 | 1.097 – 1.109 | 1.097 | 1.109 | 2.670 | 4.0 |
| `tenor` (témoin, non classé) | 1.122 | 1.121 – 1.125 | 1.121 | 1.125 | 1.814 | 19.6 |
| `java-opt` | 1.167 | 1.157 – 1.177 | 1.157 | 1.177 | 2.900 | 45.7 |
| `tenor-opt` | 1.171 | 1.170 – 1.176 | 1.170 | 1.176 | 1.168 | 2.7 |
| `tenor-single` (témoin, non classé) | 1.171 | 1.170 – 1.172 | 1.170 | 1.172 | 1.168 | 2.6 |
| `rust` (témoin, non classé) | 1.219 | 1.217 – 1.222 | 1.217 | 1.222 | 2.337 | 10.7 |
| `zig` (témoin, non classé) | 1.252 | 1.251 – 1.253 | 1.251 | 1.253 | 2.370 | 11.7 |
| `c` (témoin, non classé) | 1.262 | 1.262 – 1.263 | 1.262 | 1.263 | 2.424 | 10.7 |
| `csharp-opt` | 1.326 | 1.282 – 1.351 | 1.282 | 1.351 | 3.440 | 39.1 |
| `nim-opt` | 1.424 | 1.421 – 1.428 | 1.421 | 1.428 | 3.616 | 3.5 |
| `go` (témoin, non classé) | 1.426 | 1.424 – 1.428 | 1.424 | 1.428 | 2.527 | 18.8 |
| `nim` (témoin, non classé) | 1.583 | 1.582 – 1.589 | 1.582 | 1.589 | 3.408 | 11.0 |
| `java` (témoin, non classé) | 1.700 | 1.686 – 1.718 | 1.686 | 1.718 | 3.205 | 59.2 |
| `csharp` (témoin, non classé) | 1.821 | 1.812 – 1.831 | 1.812 | 1.831 | 3.128 | 54.7 |
| `zig-single` (témoin, non classé) | 2.363 | 2.360 – 2.364 | 2.360 | 2.364 | 2.356 | 2.2 |
| `rust-single` (témoin, non classé) | 2.480 | 2.479 – 2.485 | 2.479 | 2.485 | 2.473 | 2.1 |
| `nim-single` (témoin, non classé) | 2.539 | 2.526 – 2.541 | 2.526 | 2.541 | 2.533 | 2.1 |
| `c-single` (témoin, non classé) | 2.576 | 2.575 – 2.578 | 2.575 | 2.578 | 2.569 | 2.1 |
| `go-single` (témoin, non classé) | 2.705 | 2.704 – 2.706 | 2.704 | 2.706 | 2.706 | 2.1 |
| `java-single` (témoin, non classé) | 3.220 | 3.011 – 3.410 | 3.011 | 3.410 | 3.306 | 40.8 |
| `csharp-single` (témoin, non classé) | 3.351 | 3.328 – 3.357 | 3.328 | 3.357 | 3.380 | 32.8 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.627 | 0.609 – 0.641 | conforme |
| `c-opt` | `c-single` | 0.602 | 0.586 – 0.622 | conforme |
| `csharp-opt` | `csharp` | 0.521 | 0.479 – 0.544 | conforme |
| `go-opt` | `go-single` | 0.841 | 0.826 – 0.863 | conforme |
| `java-opt` | `java` | 0.529 | 0.523 – 0.537 | conforme |
| `nim-opt` | `nim-single` | 0.902 | 0.889 – 0.924 | conforme |
| `tenor-opt` | `tenor-single` | 1.005 | 0.966 – 1.030 | copie justifiée : copy of tenor-single; the pipeline of blocks took 1.21 to 2.5 x the memory × time of the single, from 1024 down to 128 lines (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.854 | 0.804 – 0.895 | conforme |
