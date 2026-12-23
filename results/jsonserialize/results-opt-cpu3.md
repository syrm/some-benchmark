6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 13644146534408005629).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `nim-opt` | 1.805 | 1.796 – 1.829 | 1.796 | 1.829 | 4.498 | 281.1 |
| `rust-opt` | 2.653 | 2.482 – 2.793 | 2.482 | 2.793 | 6.719 | 186.8 |
| `go-opt` | 3.007 | 2.944 – 3.133 | 2.944 | 3.133 | 7.920 | 321.9 |
| `c-opt` | 3.671 | 3.660 – 3.882 | 3.660 | 3.882 | 9.945 | 172.4 |
| `nim-single` (témoin, non classé) | 4.068 | 4.057 – 4.172 | 4.057 | 4.172 | 4.054 | 215.2 |
| `java-single` (témoin, non classé) | 4.662 | 4.401 – 5.177 | 4.401 | 5.177 | 7.472 | 1252.3 |
| `java-opt` | 4.666 | 4.395 – 4.860 | 4.395 | 4.860 | 7.250 | 1333.5 |
| `zig-opt` | 4.740 | 4.602 – 4.789 | 4.602 | 4.789 | 11.955 | 243.5 |
| `tenor-opt` | 4.776 | 4.771 – 4.787 | 4.771 | 4.787 | 4.759 | 150.7 |
| `rust-single` (témoin, non classé) | 4.804 | 4.798 – 4.814 | 4.798 | 4.814 | 4.785 | 174.8 |
| `go-single` (témoin, non classé) | 4.906 | 4.865 – 4.984 | 4.865 | 4.984 | 8.155 | 264.1 |
| `zig-single` (témoin, non classé) | 5.540 | 5.531 – 5.564 | 5.531 | 5.564 | 5.520 | 262.0 |
| `c-single` (témoin, non classé) | 7.343 | 7.333 – 7.351 | 7.333 | 7.351 | 7.316 | 162.6 |
| `tenor-single` (témoin, non classé) | 7.661 | 7.629 – 7.667 | 7.629 | 7.667 | 7.632 | 221.8 |
| `csharp-opt` | 8.462 | 8.271 – 8.713 | 8.271 | 8.713 | 12.930 | 694.5 |
| `csharp-single` (témoin, non classé) | 9.955 | 9.750 – 10.168 | 9.750 | 10.168 | 11.264 | 735.5 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.586 | 0.557 – 0.621 | conforme |
| `c-opt` | `c-single` | 0.530 | 0.528 – 0.548 | conforme |
| `csharp-opt` | `csharp-single` | 0.795 | 0.655 – 0.897 | conforme |
| `go-opt` | `go-single` | 0.748 | 0.672 – 0.780 | conforme |
| `java-opt` | `java-single` | 1.066 | 0.696 – 1.355 | copie justifiée : copy of java-single; thread pool and early release 0.99 x the single, interval 0.64 to 1.23, bench of v1.10 (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.580 | 0.573 – 0.587 | conforme |
| `tenor-opt` | `tenor-single` | 0.424 | 0.423 – 0.425 | conforme |
| `zig-opt` | `zig-single` | 0.795 | 0.782 – 0.804 | conforme |
