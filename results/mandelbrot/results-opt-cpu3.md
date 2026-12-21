5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 17402287211189100133).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.411 | – | 0.410 | 0.411 | 1.214 | 4.5 |
| `tenor` (témoin, non classé) | 0.860 | – | 0.860 | 0.862 | 1.599 | 4.5 |
| `c-opt` | 0.865 | – | 0.863 | 0.866 | 2.576 | 4.0 |
| `nim-opt` | 0.874 | – | 0.873 | 0.875 | 2.598 | 4.4 |
| `go-opt` | 0.893 | – | 0.893 | 0.894 | 2.656 | 4.0 |
| `rust-opt` | 0.896 | – | 0.895 | 0.900 | 2.669 | 4.2 |
| `zig-opt` | 0.897 | – | 0.897 | 0.899 | 2.668 | 5.1 |
| `csharp-opt` | 0.975 | – | 0.974 | 0.981 | 2.763 | 33.4 |
| `java-opt` | 1.003 | – | 0.998 | 1.017 | 2.853 | 43.4 |
| `tenor-single` (témoin, non classé) | 1.206 | – | 1.206 | 1.207 | 1.202 | 2.7 |
| `c` (témoin, non classé) | 1.437 | – | 1.431 | 1.438 | 2.549 | 4.1 |
| `nim` (témoin, non classé) | 1.468 | – | 1.466 | 1.470 | 2.595 | 4.4 |
| `rust` (témoin, non classé) | 1.492 | – | 1.486 | 1.497 | 2.657 | 4.1 |
| `zig` (témoin, non classé) | 1.495 | – | 1.491 | 1.496 | 2.668 | 5.1 |
| `go` (témoin, non classé) | 1.496 | – | 1.496 | 1.497 | 2.662 | 4.0 |
| `csharp` (témoin, non classé) | 1.586 | – | 1.584 | 1.587 | 2.763 | 33.0 |
| `java` (témoin, non classé) | 1.612 | – | 1.609 | 1.621 | 2.888 | 45.1 |
| `nim-single` (témoin, non classé) | 2.601 | – | 2.600 | 2.601 | 2.593 | 2.1 |
| `c-single` (témoin, non classé) | 2.649 | – | 2.648 | 2.650 | 2.642 | 2.2 |
| `go-single` (témoin, non classé) | 2.659 | – | 2.650 | 2.659 | 2.657 | 2.1 |
| `zig-single` (témoin, non classé) | 2.675 | – | 2.672 | 2.675 | 2.667 | 2.3 |
| `rust-single` (témoin, non classé) | 2.680 | – | 2.677 | 2.682 | 2.672 | 2.1 |
| `csharp-single` (témoin, non classé) | 2.784 | – | 2.782 | 2.791 | 2.813 | 35.1 |
| `java-single` (témoin, non classé) | 2.805 | – | 2.799 | 2.810 | 2.869 | 41.4 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.601 | 0.598 – 0.605 | conforme |
| `c-opt` | `c` | 0.602 | 0.602 – 0.605 | conforme |
| `csharp-opt` | `csharp` | 0.614 | 0.614 – 0.619 | conforme |
| `go-opt` | `go` | 0.597 | 0.597 – 0.598 | conforme |
| `java-opt` | `java` | 0.622 | 0.616 – 0.632 | conforme |
| `nim-opt` | `nim` | 0.596 | 0.595 – 0.596 | conforme |
| `tenor-opt` | `tenor` | 0.477 | 0.477 – 0.478 | conforme |
| `zig-opt` | `zig` | 0.600 | 0.600 – 0.602 | conforme |
