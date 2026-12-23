6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 11889256470511960974).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 1.006 | 1.002 – 1.010 | 1.002 | 1.010 | 2.530 | 3.3 |
| `go-opt` | 1.015 | 1.012 – 1.019 | 1.012 | 1.019 | 2.556 | 4.6 |
| `c-opt` | 1.023 | 1.018 – 1.025 | 1.018 | 1.025 | 2.583 | 3.2 |
| `zig-opt` | 1.104 | 1.099 – 1.109 | 1.099 | 1.109 | 2.677 | 4.0 |
| `tenor` (témoin, non classé) | 1.124 | 1.121 – 1.126 | 1.121 | 1.126 | 1.813 | 19.5 |
| `java-opt` | 1.178 | 1.175 – 1.185 | 1.175 | 1.185 | 2.929 | 45.7 |
| `tenor-opt` | 1.185 | 1.183 – 1.188 | 1.183 | 1.188 | 1.181 | 2.6 |
| `tenor-single` (témoin, non classé) | 1.186 | 1.172 – 1.186 | 1.172 | 1.186 | 1.181 | 2.7 |
| `rust` (témoin, non classé) | 1.220 | 1.219 – 1.223 | 1.219 | 1.223 | 2.334 | 10.8 |
| `zig` (témoin, non classé) | 1.252 | 1.251 – 1.253 | 1.251 | 1.253 | 2.367 | 11.8 |
| `c` (témoin, non classé) | 1.262 | 1.261 – 1.265 | 1.261 | 1.265 | 2.417 | 10.8 |
| `csharp-opt` | 1.317 | 1.299 – 1.351 | 1.299 | 1.351 | 3.420 | 39.2 |
| `go` (témoin, non classé) | 1.426 | 1.424 – 1.427 | 1.424 | 1.427 | 2.524 | 18.9 |
| `nim-opt` | 1.430 | 1.428 – 1.435 | 1.428 | 1.435 | 3.623 | 3.5 |
| `nim` (témoin, non classé) | 1.588 | 1.584 – 1.600 | 1.584 | 1.600 | 3.411 | 11.0 |
| `java` (témoin, non classé) | 1.679 | 1.641 – 1.695 | 1.641 | 1.695 | 3.113 | 58.6 |
| `csharp` (témoin, non classé) | 1.822 | 1.820 – 1.839 | 1.820 | 1.839 | 3.127 | 54.8 |
| `zig-single` (témoin, non classé) | 2.362 | 2.361 – 2.367 | 2.361 | 2.367 | 2.354 | 2.3 |
| `rust-single` (témoin, non classé) | 2.481 | 2.481 – 2.486 | 2.481 | 2.486 | 2.473 | 2.1 |
| `nim-single` (témoin, non classé) | 2.541 | 2.540 – 2.543 | 2.540 | 2.543 | 2.533 | 2.2 |
| `c-single` (témoin, non classé) | 2.580 | 2.578 – 2.581 | 2.578 | 2.581 | 2.570 | 2.1 |
| `go-single` (témoin, non classé) | 2.707 | 2.705 – 2.708 | 2.705 | 2.708 | 2.706 | 2.1 |
| `java-single` (témoin, non classé) | 3.227 | 3.213 – 3.368 | 3.213 | 3.368 | 3.318 | 40.8 |
| `csharp-single` (témoin, non classé) | 3.357 | 3.351 – 3.363 | 3.351 | 3.363 | 3.382 | 33.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.632 | 0.616 – 0.647 | conforme |
| `c-opt` | `c-single` | 0.604 | 0.586 – 0.629 | conforme |
| `csharp-opt` | `csharp` | 0.514 | 0.496 – 0.530 | conforme |
| `go-opt` | `go-single` | 0.829 | 0.826 – 0.864 | conforme |
| `java-opt` | `java` | 0.546 | 0.538 – 0.559 | conforme |
| `nim-opt` | `nim-single` | 0.904 | 0.900 – 0.922 | conforme |
| `tenor-opt` | `tenor-single` | 0.968 | 0.953 – 1.001 | copie justifiée : copy of tenor-single; the pipeline of blocks took 1.21 to 2.5 x the memory × time of the single, from 1024 down to 128 lines (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.821 | 0.808 – 0.860 | conforme |
