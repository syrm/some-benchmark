6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 6935623129948072182).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.411 | 0.410 – 0.412 | 0.410 | 0.412 | 1.215 | 4.6 |
| `tenor` (témoin, non classé) | 0.644 | 0.643 – 0.645 | 0.643 | 0.645 | 1.214 | 4.6 |
| `c-opt` | 0.865 | 0.862 – 0.866 | 0.862 | 0.866 | 2.575 | 4.0 |
| `nim-opt` | 0.874 | 0.872 – 0.875 | 0.872 | 0.875 | 2.597 | 4.3 |
| `go-opt` | 0.894 | 0.893 – 0.895 | 0.893 | 0.895 | 2.658 | 4.0 |
| `rust-opt` | 0.898 | 0.895 – 0.900 | 0.895 | 0.900 | 2.672 | 4.1 |
| `zig-opt` | 0.898 | 0.895 – 0.899 | 0.895 | 0.899 | 2.668 | 5.1 |
| `csharp-opt` | 0.977 | 0.973 – 0.986 | 0.973 | 0.986 | 2.766 | 33.2 |
| `java-opt` | 1.007 | 0.995 – 1.018 | 0.995 | 1.018 | 2.865 | 43.3 |
| `tenor-single` (témoin, non classé) | 1.202 | 1.202 – 1.205 | 1.202 | 1.205 | 1.198 | 2.7 |
| `c` (témoin, non classé) | 1.438 | 1.433 – 1.439 | 1.433 | 1.439 | 2.552 | 4.1 |
| `nim` (témoin, non classé) | 1.466 | 1.465 – 1.468 | 1.465 | 1.468 | 2.595 | 4.4 |
| `rust` (témoin, non classé) | 1.490 | 1.487 – 1.494 | 1.487 | 1.494 | 2.654 | 4.1 |
| `go` (témoin, non classé) | 1.495 | 1.493 – 1.496 | 1.493 | 1.496 | 2.662 | 4.0 |
| `zig` (témoin, non classé) | 1.495 | 1.490 – 1.495 | 1.490 | 1.495 | 2.668 | 5.1 |
| `csharp` (témoin, non classé) | 1.589 | 1.587 – 1.592 | 1.587 | 1.592 | 2.763 | 33.1 |
| `java` (témoin, non classé) | 1.609 | 1.600 – 1.636 | 1.600 | 1.636 | 2.893 | 45.1 |
| `nim-single` (témoin, non classé) | 2.601 | 2.598 – 2.603 | 2.598 | 2.603 | 2.594 | 2.1 |
| `c-single` (témoin, non classé) | 2.650 | 2.646 – 2.650 | 2.646 | 2.650 | 2.642 | 2.3 |
| `go-single` (témoin, non classé) | 2.658 | 2.657 – 2.659 | 2.657 | 2.659 | 2.657 | 2.1 |
| `zig-single` (témoin, non classé) | 2.674 | 2.669 – 2.675 | 2.669 | 2.675 | 2.666 | 2.2 |
| `rust-single` (témoin, non classé) | 2.680 | 2.676 – 2.680 | 2.676 | 2.680 | 2.672 | 2.1 |
| `csharp-single` (témoin, non classé) | 2.782 | 2.775 – 2.788 | 2.775 | 2.788 | 2.811 | 35.1 |
| `java-single` (témoin, non classé) | 2.805 | 2.726 – 2.816 | 2.726 | 2.816 | 2.872 | 41.3 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.644 | 0.618 – 0.660 | conforme |
| `c-opt` | `c` | 0.585 | 0.571 – 0.598 | conforme |
| `csharp-opt` | `csharp` | 0.617 | 0.613 – 0.621 | conforme |
| `go-opt` | `go-single` | 0.636 | 0.636 – 0.637 | conforme |
| `java-opt` | `java` | 0.601 | 0.594 – 0.609 | conforme |
| `nim-opt` | `nim-single` | 0.682 | 0.666 – 0.706 | conforme |
| `tenor-opt` | `tenor` | 0.638 | 0.629 – 0.655 | conforme |
| `zig-opt` | `zig-single` | 0.772 | 0.762 – 0.781 | conforme |
