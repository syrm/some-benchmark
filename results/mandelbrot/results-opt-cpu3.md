6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 1325833629885193049).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.412 | 0.411 – 0.416 | 0.411 | 0.416 | 1.215 | 4.7 |
| `tenor` (témoin, non classé) | 0.644 | 0.644 – 0.645 | 0.644 | 0.645 | 1.215 | 4.6 |
| `c-opt` | 0.865 | 0.864 – 0.866 | 0.864 | 0.866 | 2.576 | 4.1 |
| `nim-opt` | 0.875 | 0.873 – 0.875 | 0.873 | 0.875 | 2.599 | 4.4 |
| `go-opt` | 0.894 | 0.893 – 0.895 | 0.893 | 0.895 | 2.657 | 4.0 |
| `zig-opt` | 0.898 | 0.895 – 0.899 | 0.895 | 0.899 | 2.671 | 5.1 |
| `rust-opt` | 0.898 | 0.895 – 0.899 | 0.895 | 0.899 | 2.674 | 4.1 |
| `csharp-opt` | 0.976 | 0.975 – 0.981 | 0.975 | 0.981 | 2.765 | 33.3 |
| `java-opt` | 1.002 | 0.989 – 1.014 | 0.989 | 1.014 | 2.849 | 43.4 |
| `tenor-single` (témoin, non classé) | 1.203 | 1.202 – 1.203 | 1.202 | 1.203 | 1.198 | 2.7 |
| `c` (témoin, non classé) | 1.438 | 1.433 – 1.439 | 1.433 | 1.439 | 2.552 | 4.1 |
| `nim` (témoin, non classé) | 1.467 | 1.464 – 1.468 | 1.464 | 1.468 | 2.595 | 4.4 |
| `rust` (témoin, non classé) | 1.492 | 1.484 – 1.494 | 1.484 | 1.494 | 2.656 | 4.1 |
| `go` (témoin, non classé) | 1.495 | 1.494 – 1.497 | 1.494 | 1.497 | 2.664 | 4.0 |
| `zig` (témoin, non classé) | 1.495 | 1.493 – 1.496 | 1.493 | 1.496 | 2.668 | 5.1 |
| `csharp` (témoin, non classé) | 1.586 | 1.583 – 1.588 | 1.583 | 1.588 | 2.759 | 33.1 |
| `java` (témoin, non classé) | 1.616 | 1.609 – 1.619 | 1.609 | 1.619 | 2.896 | 45.1 |
| `nim-single` (témoin, non classé) | 2.600 | 2.599 – 2.601 | 2.599 | 2.601 | 2.592 | 2.2 |
| `c-single` (témoin, non classé) | 2.650 | 2.647 – 2.651 | 2.647 | 2.651 | 2.642 | 2.2 |
| `go-single` (témoin, non classé) | 2.658 | 2.658 – 2.659 | 2.658 | 2.659 | 2.657 | 2.1 |
| `zig-single` (témoin, non classé) | 2.675 | 2.673 – 2.675 | 2.673 | 2.675 | 2.667 | 2.2 |
| `rust-single` (témoin, non classé) | 2.680 | 2.678 – 2.682 | 2.678 | 2.682 | 2.672 | 2.1 |
| `csharp-single` (témoin, non classé) | 2.783 | 2.781 – 2.784 | 2.781 | 2.784 | 2.813 | 35.1 |
| `java-single` (témoin, non classé) | 2.801 | 2.729 – 2.811 | 2.729 | 2.811 | 2.874 | 41.5 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.602 | 0.601 – 0.603 | conforme |
| `c-opt` | `c` | 0.602 | 0.601 – 0.603 | conforme |
| `csharp-opt` | `csharp` | 0.615 | 0.614 – 0.618 | conforme |
| `go-opt` | `go` | 0.598 | 0.597 – 0.598 | conforme |
| `java-opt` | `java` | 0.620 | 0.615 – 0.627 | conforme |
| `nim-opt` | `nim` | 0.596 | 0.595 – 0.597 | conforme |
| `tenor-opt` | `tenor` | 0.639 | 0.638 – 0.643 | conforme |
| `zig-opt` | `zig` | 0.601 | 0.600 – 0.602 | conforme |
