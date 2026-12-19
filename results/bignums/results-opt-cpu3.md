5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 1094872662925578697).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 3.373 | – | 3.371 | 3.376 | 3.835 | 2.4 |
| `zig-opt` | 3.374 | – | 3.372 | 3.374 | 3.832 | 3.0 |
| `c-opt` | 3.376 | – | 3.376 | 3.377 | 3.836 | 2.3 |
| `nim-opt` | 3.730 | – | 3.727 | 3.772 | 4.286 | 2.8 |
| `go-opt` | 3.788 | – | 3.787 | 3.796 | 4.919 | 6.5 |
| `java-opt` | 3.803 | – | 3.798 | 3.826 | 5.733 | 56.2 |
| `c-single` (témoin, non classé) | 3.826 | – | 3.823 | 3.829 | 3.815 | 2.2 |
| `rust-single` (témoin, non classé) | 3.834 | – | 3.833 | 3.960 | 3.822 | 2.3 |
| `zig-single` (témoin, non classé) | 3.843 | – | 3.843 | 3.867 | 3.832 | 2.3 |
| `csharp-opt` | 4.117 | – | 4.115 | 4.119 | 5.516 | 39.0 |
| `nim-single` (témoin, non classé) | 4.292 | – | 4.287 | 4.300 | 4.279 | 2.3 |
| `tenor-opt` | 4.796 | – | 4.796 | 4.799 | 5.873 | 3.5 |
| `java-single` (témoin, non classé) | 4.915 | – | 4.911 | 5.010 | 5.488 | 51.0 |
| `go-single` (témoin, non classé) | 4.922 | – | 4.920 | 4.925 | 4.920 | 6.0 |
| `csharp-single` (témoin, non classé) | 5.196 | – | 5.190 | 5.198 | 5.245 | 38.1 |
| `tenor-single` (témoin, non classé) | 5.793 | – | 5.792 | 5.795 | 5.777 | 2.9 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.880 | 0.852 – 0.881 | conforme |
| `c-opt` | `c-single` | 0.883 | 0.882 – 0.883 | conforme |
| `csharp-opt` | `csharp-single` | 0.792 | 0.792 – 0.793 | conforme |
| `go-opt` | `go-single` | 0.770 | 0.770 – 0.771 | conforme |
| `java-opt` | `java-single` | 0.774 | 0.758 – 0.776 | conforme |
| `nim-opt` | `nim-single` | 0.869 | 0.868 – 0.880 | conforme |
| `tenor-opt` | `tenor-single` | 0.828 | 0.828 – 0.828 | conforme |
| `zig-opt` | `zig-single` | 0.878 | 0.872 – 0.878 | conforme |
