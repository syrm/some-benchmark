6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 7744259311019684695).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.411 | 0.409 – 0.413 | 0.409 | 0.413 | 1.213 | 4.6 |
| `tenor` (témoin, non classé) | 0.642 | 0.642 – 0.642 | 0.642 | 0.642 | 1.212 | 4.6 |
| `c-opt` | 0.855 | 0.855 – 0.855 | 0.855 | 0.855 | 2.548 | 4.0 |
| `nim-opt` | 0.866 | 0.866 – 0.866 | 0.866 | 0.866 | 2.576 | 4.4 |
| `go-opt` | 0.885 | 0.884 – 0.891 | 0.884 | 0.891 | 2.633 | 4.0 |
| `zig-opt` | 0.886 | 0.885 – 0.886 | 0.885 | 0.886 | 2.636 | 5.1 |
| `rust-opt` | 0.886 | 0.885 – 0.886 | 0.885 | 0.886 | 2.639 | 4.1 |
| `csharp-opt` | 0.966 | 0.966 – 0.972 | 0.966 | 0.972 | 2.743 | 33.3 |
| `java-opt` | 0.987 | 0.981 – 0.996 | 0.981 | 0.996 | 2.813 | 43.3 |
| `tenor-single` (témoin, non classé) | 1.201 | 1.201 – 1.201 | 1.201 | 1.201 | 1.198 | 2.7 |
| `c` (témoin, non classé) | 1.423 | 1.423 – 1.423 | 1.423 | 1.423 | 2.527 | 4.1 |
| `nim` (témoin, non classé) | 1.456 | 1.455 – 1.456 | 1.455 | 1.456 | 2.575 | 4.4 |
| `rust` (témoin, non classé) | 1.474 | 1.474 – 1.474 | 1.474 | 1.474 | 2.625 | 4.1 |
| `zig` (témoin, non classé) | 1.480 | 1.479 – 1.480 | 1.479 | 1.480 | 2.642 | 5.1 |
| `go` (témoin, non classé) | 1.481 | 1.480 – 1.483 | 1.480 | 1.483 | 2.639 | 4.0 |
| `csharp` (témoin, non classé) | 1.570 | 1.569 – 1.575 | 1.569 | 1.575 | 2.736 | 33.1 |
| `java` (témoin, non classé) | 1.605 | 1.603 – 1.612 | 1.603 | 1.612 | 2.886 | 45.0 |
| `nim-single` (témoin, non classé) | 2.577 | 2.577 – 2.578 | 2.577 | 2.578 | 2.571 | 2.2 |
| `c-single` (témoin, non classé) | 2.623 | 2.622 – 2.623 | 2.622 | 2.623 | 2.617 | 2.2 |
| `go-single` (témoin, non classé) | 2.633 | 2.632 – 2.650 | 2.632 | 2.650 | 2.633 | 2.1 |
| `rust-single` (témoin, non classé) | 2.645 | 2.645 – 2.645 | 2.645 | 2.645 | 2.639 | 2.2 |
| `zig-single` (témoin, non classé) | 2.647 | 2.647 – 2.647 | 2.647 | 2.647 | 2.641 | 2.3 |
| `csharp-single` (témoin, non classé) | 2.759 | 2.758 – 2.759 | 2.758 | 2.759 | 2.790 | 35.2 |
| `java-single` (témoin, non classé) | 2.787 | 2.785 – 2.793 | 2.785 | 2.793 | 2.865 | 41.3 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.638 | 0.637 – 0.655 | conforme |
| `c-opt` | `c-single` | 0.600 | 0.572 – 0.628 | conforme |
| `csharp-opt` | `csharp` | 0.619 | 0.615 – 0.622 | conforme |
| `go-opt` | `go-single` | 0.636 | 0.632 – 0.648 | conforme |
| `java-opt` | `java` | 0.592 | 0.587 – 0.601 | conforme |
| `nim-opt` | `nim-single` | 0.684 | 0.670 – 0.708 | conforme |
| `tenor-opt` | `tenor` | 0.644 | 0.639 – 0.673 | conforme |
| `zig-opt` | `zig-single` | 0.759 | 0.750 – 0.768 | conforme |
