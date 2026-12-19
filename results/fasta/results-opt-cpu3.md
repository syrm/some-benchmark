5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 7644849341966662418).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.697 | – | 0.694 | 0.697 | 1.610 | 19.9 |
| `rust-opt` | 0.855 | – | 0.851 | 0.856 | 2.336 | 19.2 |
| `c-opt` | 0.919 | – | 0.916 | 0.919 | 2.492 | 19.1 |
| `zig-opt` | 0.922 | – | 0.920 | 0.929 | 2.517 | 19.9 |
| `go-opt` | 0.938 | – | 0.935 | 0.940 | 2.539 | 34.9 |
| `tenor` (témoin, non classé) | 1.029 | – | 1.025 | 1.030 | 1.696 | 11.4 |
| `tenor-single` (témoin, non classé) | 1.079 | – | 1.072 | 1.080 | 1.074 | 2.6 |
| `java-opt` | 1.130 | – | 1.108 | 1.148 | 2.900 | 66.4 |
| `rust` (témoin, non classé) | 1.221 | – | 1.219 | 1.224 | 2.336 | 10.8 |
| `csharp-opt` | 1.230 | – | 1.197 | 1.243 | 3.178 | 68.6 |
| `zig` (témoin, non classé) | 1.253 | – | 1.252 | 1.253 | 2.369 | 11.7 |
| `nim-opt` | 1.258 | – | 1.256 | 1.266 | 3.483 | 19.4 |
| `c` (témoin, non classé) | 1.262 | – | 1.262 | 1.264 | 2.419 | 10.7 |
| `go` (témoin, non classé) | 1.426 | – | 1.426 | 1.428 | 2.527 | 18.8 |
| `nim` (témoin, non classé) | 1.586 | – | 1.585 | 1.588 | 3.413 | 11.1 |
| `java` (témoin, non classé) | 1.689 | – | 1.671 | 1.702 | 3.157 | 59.0 |
| `csharp` (témoin, non classé) | 1.835 | – | 1.819 | 1.842 | 3.181 | 54.8 |
| `zig-single` (témoin, non classé) | 2.363 | – | 2.362 | 2.363 | 2.354 | 2.3 |
| `rust-single` (témoin, non classé) | 2.483 | – | 2.479 | 2.484 | 2.475 | 2.1 |
| `nim-single` (témoin, non classé) | 2.542 | – | 2.537 | 2.546 | 2.533 | 2.2 |
| `c-single` (témoin, non classé) | 2.579 | – | 2.578 | 2.580 | 2.570 | 2.1 |
| `go-single` (témoin, non classé) | 2.706 | – | 2.705 | 2.708 | 2.705 | 2.1 |
| `java-single` (témoin, non classé) | 3.217 | – | 2.929 | 3.222 | 3.305 | 40.8 |
| `csharp-single` (témoin, non classé) | 3.356 | – | 3.353 | 3.366 | 3.383 | 33.0 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.701 | 0.696 – 0.702 | conforme |
| `c-opt` | `c` | 0.728 | 0.726 – 0.728 | conforme |
| `csharp-opt` | `csharp` | 0.670 | 0.658 – 0.675 | conforme |
| `go-opt` | `go` | 0.658 | 0.655 – 0.659 | conforme |
| `java-opt` | `java` | 0.669 | 0.663 – 0.675 | conforme |
| `nim-opt` | `nim` | 0.793 | 0.791 – 0.798 | conforme |
| `tenor-opt` | `tenor` | 0.677 | 0.674 – 0.680 | conforme |
| `zig-opt` | `zig` | 0.736 | 0.735 – 0.742 | conforme |
