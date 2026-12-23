6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 2880329195454043371).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.410 | 0.410 – 0.411 | 0.410 | 0.411 | 1.212 | 4.8 |
| `tenor` (témoin, non classé) | 0.643 | 0.642 – 0.643 | 0.642 | 0.643 | 1.213 | 4.6 |
| `c-opt` | 0.856 | 0.856 – 0.856 | 0.856 | 0.856 | 2.548 | 4.1 |
| `nim-opt` | 0.866 | 0.866 – 0.866 | 0.866 | 0.866 | 2.576 | 4.4 |
| `go-opt` | 0.885 | 0.885 – 0.886 | 0.885 | 0.886 | 2.633 | 4.0 |
| `rust-opt` | 0.886 | 0.886 – 0.887 | 0.886 | 0.887 | 2.639 | 4.2 |
| `zig-opt` | 0.886 | 0.886 – 0.887 | 0.886 | 0.887 | 2.636 | 5.1 |
| `csharp-opt` | 0.968 | 0.967 – 0.968 | 0.967 | 0.968 | 2.744 | 33.3 |
| `java-opt` | 0.993 | 0.990 – 1.004 | 0.990 | 1.004 | 2.832 | 43.4 |
| `tenor-single` (témoin, non classé) | 1.202 | 1.201 – 1.202 | 1.201 | 1.202 | 1.198 | 2.7 |
| `c` (témoin, non classé) | 1.423 | 1.423 – 1.424 | 1.423 | 1.424 | 2.527 | 4.1 |
| `nim` (témoin, non classé) | 1.456 | 1.456 – 1.457 | 1.456 | 1.457 | 2.574 | 4.4 |
| `rust` (témoin, non classé) | 1.475 | 1.474 – 1.475 | 1.474 | 1.475 | 2.625 | 4.1 |
| `zig` (témoin, non classé) | 1.480 | 1.480 – 1.480 | 1.480 | 1.480 | 2.642 | 5.1 |
| `go` (témoin, non classé) | 1.481 | 1.480 – 1.482 | 1.480 | 1.482 | 2.638 | 4.0 |
| `csharp` (témoin, non classé) | 1.571 | 1.570 – 1.577 | 1.570 | 1.577 | 2.736 | 33.1 |
| `java` (témoin, non classé) | 1.608 | 1.606 – 1.621 | 1.606 | 1.621 | 2.890 | 45.0 |
| `nim-single` (témoin, non classé) | 2.578 | 2.577 – 2.580 | 2.577 | 2.580 | 2.571 | 2.2 |
| `c-single` (témoin, non classé) | 2.623 | 2.623 – 2.623 | 2.623 | 2.623 | 2.617 | 2.2 |
| `go-single` (témoin, non classé) | 2.633 | 2.633 – 2.634 | 2.633 | 2.634 | 2.633 | 2.1 |
| `rust-single` (témoin, non classé) | 2.645 | 2.645 – 2.646 | 2.645 | 2.646 | 2.639 | 2.1 |
| `zig-single` (témoin, non classé) | 2.648 | 2.648 – 2.648 | 2.648 | 2.648 | 2.641 | 2.2 |
| `csharp-single` (témoin, non classé) | 2.760 | 2.760 – 2.761 | 2.760 | 2.761 | 2.790 | 35.1 |
| `java-single` (témoin, non classé) | 2.787 | 2.782 – 2.792 | 2.782 | 2.792 | 2.858 | 41.4 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.656 | 0.643 – 0.665 | conforme |
| `c-opt` | `c` | 0.590 | 0.566 – 0.605 | conforme |
| `csharp-opt` | `csharp` | 0.620 | 0.614 – 0.623 | conforme |
| `go-opt` | `go-single` | 0.636 | 0.616 – 0.637 | conforme |
| `java-opt` | `java` | 0.595 | 0.592 – 0.603 | conforme |
| `nim-opt` | `nim-single` | 0.682 | 0.670 – 0.711 | conforme |
| `tenor-opt` | `tenor` | 0.658 | 0.632 – 0.673 | conforme |
| `zig-opt` | `zig-single` | 0.776 | 0.769 – 0.803 | conforme |
