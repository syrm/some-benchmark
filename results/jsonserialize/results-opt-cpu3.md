6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 11293124678281645717).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `nim-opt` | 1.815 | 1.794 – 1.848 | 1.794 | 1.848 | 4.514 | 280.6 |
| `rust-opt` | 2.704 | 2.545 – 2.748 | 2.545 | 2.748 | 6.685 | 185.2 |
| `go-opt` | 2.990 | 2.894 – 3.157 | 2.894 | 3.157 | 7.981 | 316.6 |
| `java-opt` | 3.277 | 2.899 – 3.739 | 2.899 | 3.739 | 8.144 | 1395.6 |
| `c-opt` | 3.670 | 3.651 – 3.679 | 3.651 | 3.679 | 9.950 | 172.4 |
| `nim-single` (témoin, non classé) | 4.086 | 4.055 – 4.101 | 4.055 | 4.101 | 4.070 | 215.3 |
| `java-single` (témoin, non classé) | 4.618 | 4.286 – 4.854 | 4.286 | 4.854 | 7.682 | 1201.9 |
| `zig-opt` | 4.732 | 4.675 – 4.778 | 4.675 | 4.778 | 11.929 | 243.4 |
| `tenor-opt` | 4.779 | 4.770 – 4.798 | 4.770 | 4.798 | 4.762 | 150.7 |
| `rust-single` (témoin, non classé) | 4.810 | 4.787 – 4.825 | 4.787 | 4.825 | 4.792 | 174.8 |
| `go-single` (témoin, non classé) | 4.897 | 4.854 – 4.973 | 4.854 | 4.973 | 8.224 | 253.4 |
| `zig-single` (témoin, non classé) | 5.552 | 5.545 – 5.563 | 5.545 | 5.563 | 5.532 | 262.0 |
| `c-single` (témoin, non classé) | 7.346 | 7.340 – 7.353 | 7.340 | 7.353 | 7.319 | 162.7 |
| `tenor-single` (témoin, non classé) | 7.667 | 7.648 – 7.709 | 7.648 | 7.709 | 7.638 | 221.8 |
| `csharp-opt` | 8.353 | 8.309 – 8.497 | 8.309 | 8.497 | 12.827 | 726.5 |
| `csharp-single` (témoin, non classé) | 9.933 | 9.758 – 10.221 | 9.758 | 10.221 | 11.215 | 738.2 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.562 | 0.536 – 0.572 | conforme |
| `c-opt` | `c-single` | 0.500 | 0.498 – 0.501 | conforme |
| `csharp-opt` | `csharp-single` | 0.841 | 0.824 – 0.853 | conforme |
| `go-opt` | `go-single` | 0.611 | 0.596 – 0.625 | conforme |
| `java-opt` | `java-single` | 0.709 | 0.619 – 0.833 | conforme |
| `nim-opt` | `nim-single` | 0.444 | 0.441 – 0.449 | conforme |
| `tenor-opt` | `tenor-single` | 0.623 | 0.620 – 0.625 | conforme |
| `zig-opt` | `zig-single` | 0.852 | 0.846 – 0.858 | conforme |
