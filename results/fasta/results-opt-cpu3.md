6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 9556258320568590801).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.712 | 0.708 – 0.732 | 0.708 | 0.732 | 1.774 | 31.0 |
| `rust-opt` | 0.857 | 0.851 – 0.865 | 0.851 | 0.865 | 2.334 | 19.2 |
| `c-opt` | 0.920 | 0.916 – 0.922 | 0.916 | 0.922 | 2.491 | 18.9 |
| `zig-opt` | 0.924 | 0.921 – 0.927 | 0.921 | 0.927 | 2.517 | 19.9 |
| `go-opt` | 0.938 | 0.937 – 0.941 | 0.937 | 0.941 | 2.537 | 34.8 |
| `tenor` (témoin, non classé) | 1.125 | 1.120 – 1.134 | 1.120 | 1.134 | 1.816 | 19.5 |
| `java-opt` | 1.127 | 1.107 – 1.164 | 1.107 | 1.164 | 2.880 | 66.3 |
| `tenor-single` (témoin, non classé) | 1.186 | 1.185 – 1.191 | 1.185 | 1.191 | 1.182 | 2.7 |
| `csharp-opt` | 1.207 | 1.181 – 1.238 | 1.181 | 1.238 | 3.109 | 68.6 |
| `rust` (témoin, non classé) | 1.220 | 1.218 – 1.221 | 1.218 | 1.221 | 2.334 | 10.7 |
| `zig` (témoin, non classé) | 1.253 | 1.251 – 1.254 | 1.251 | 1.254 | 2.369 | 11.7 |
| `nim-opt` | 1.256 | 1.256 – 1.264 | 1.256 | 1.264 | 3.481 | 19.5 |
| `c` (témoin, non classé) | 1.262 | 1.262 – 1.265 | 1.262 | 1.265 | 2.420 | 10.7 |
| `go` (témoin, non classé) | 1.426 | 1.425 – 1.428 | 1.425 | 1.428 | 2.526 | 18.8 |
| `nim` (témoin, non classé) | 1.586 | 1.583 – 1.589 | 1.583 | 1.589 | 3.411 | 11.0 |
| `java` (témoin, non classé) | 1.691 | 1.647 – 1.727 | 1.647 | 1.727 | 3.161 | 59.1 |
| `csharp` (témoin, non classé) | 1.833 | 1.818 – 1.868 | 1.818 | 1.868 | 3.159 | 54.7 |
| `zig-single` (témoin, non classé) | 2.363 | 2.361 – 2.364 | 2.361 | 2.364 | 2.355 | 2.3 |
| `rust-single` (témoin, non classé) | 2.481 | 2.479 – 2.483 | 2.479 | 2.483 | 2.473 | 2.1 |
| `nim-single` (témoin, non classé) | 2.539 | 2.530 – 2.544 | 2.530 | 2.544 | 2.531 | 2.2 |
| `c-single` (témoin, non classé) | 2.579 | 2.577 – 2.580 | 2.577 | 2.580 | 2.570 | 2.1 |
| `go-single` (témoin, non classé) | 2.707 | 2.704 – 2.708 | 2.704 | 2.708 | 2.706 | 2.1 |
| `java-single` (témoin, non classé) | 3.217 | 3.012 – 3.384 | 3.012 | 3.384 | 3.300 | 40.8 |
| `csharp-single` (témoin, non classé) | 3.357 | 3.350 – 3.365 | 3.350 | 3.365 | 3.384 | 32.9 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.703 | 0.698 – 0.708 | conforme |
| `c-opt` | `c` | 0.729 | 0.725 – 0.730 | conforme |
| `csharp-opt` | `csharp` | 0.659 | 0.638 – 0.678 | conforme |
| `go-opt` | `go` | 0.658 | 0.657 – 0.659 | conforme |
| `java-opt` | `java` | 0.667 | 0.653 – 0.685 | conforme |
| `nim-opt` | `nim` | 0.792 | 0.791 – 0.797 | conforme |
| `tenor-opt` | `tenor` | 0.633 | 0.630 – 0.646 | conforme |
| `zig-opt` | `zig` | 0.738 | 0.736 – 0.740 | conforme |
