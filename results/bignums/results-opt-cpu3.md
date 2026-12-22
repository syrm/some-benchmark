6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 7005973584151886996).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 3.372 | 3.371 – 3.374 | 3.371 | 3.374 | 3.834 | 2.3 |
| `zig-opt` | 3.373 | 3.373 – 3.396 | 3.373 | 3.396 | 3.831 | 3.0 |
| `c-opt` | 3.376 | 3.375 – 3.380 | 3.375 | 3.380 | 3.836 | 2.3 |
| `nim-opt` | 3.732 | 3.730 – 3.768 | 3.730 | 3.768 | 4.287 | 2.7 |
| `go-opt` | 3.789 | 3.786 – 3.797 | 3.786 | 3.797 | 4.919 | 6.6 |
| `c-single` (témoin, non classé) | 3.825 | 3.824 – 3.828 | 3.824 | 3.828 | 3.814 | 2.3 |
| `rust-single` (témoin, non classé) | 3.833 | 3.832 – 3.840 | 3.832 | 3.840 | 3.822 | 2.2 |
| `zig-single` (témoin, non classé) | 3.842 | 3.841 – 3.843 | 3.841 | 3.843 | 3.831 | 2.3 |
| `java-opt` | 3.865 | 3.805 – 3.896 | 3.805 | 3.896 | 5.697 | 56.7 |
| `csharp-opt` | 4.115 | 4.114 – 4.119 | 4.114 | 4.119 | 5.514 | 39.1 |
| `nim-single` (témoin, non classé) | 4.292 | 4.286 – 4.313 | 4.286 | 4.313 | 4.280 | 2.3 |
| `tenor-opt` | 4.802 | 4.801 – 4.807 | 4.801 | 4.807 | 5.878 | 3.6 |
| `go-single` (témoin, non classé) | 4.920 | 4.919 – 4.923 | 4.919 | 4.923 | 4.918 | 6.2 |
| `java-single` (témoin, non classé) | 4.961 | 4.912 – 5.019 | 4.912 | 5.019 | 5.526 | 51.1 |
| `csharp-single` (témoin, non classé) | 5.194 | 5.190 – 5.199 | 5.190 | 5.199 | 5.244 | 38.1 |
| `tenor-single` (témoin, non classé) | 6.106 | 6.106 – 6.108 | 6.106 | 6.108 | 6.090 | 2.9 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.880 | 0.879 – 0.881 | conforme |
| `c-opt` | `c-single` | 0.883 | 0.882 – 0.883 | conforme |
| `csharp-opt` | `csharp-single` | 0.792 | 0.792 – 0.793 | conforme |
| `go-opt` | `go-single` | 0.770 | 0.770 – 0.771 | conforme |
| `java-opt` | `java-single` | 0.779 | 0.767 – 0.792 | conforme |
| `nim-opt` | `nim-single` | 0.870 | 0.866 – 0.874 | conforme |
| `tenor-opt` | `tenor-single` | 0.787 | 0.786 – 0.787 | conforme |
| `zig-opt` | `zig-single` | 0.878 | 0.878 – 0.881 | conforme |
