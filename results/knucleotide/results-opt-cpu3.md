6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 15951555325058874792).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.802 | 0.798 – 0.807 | 0.798 | 0.807 | 2.174 | 43.4 |
| `rust-opt` | 0.824 | 0.823 – 0.827 | 0.823 | 0.827 | 2.211 | 42.2 |
| `c` (témoin, non classé) | 0.899 | 0.898 – 0.902 | 0.898 | 0.902 | 2.452 | 42.3 |
| `rust` (témoin, non classé) | 0.919 | 0.915 – 0.922 | 0.915 | 0.922 | 2.479 | 42.3 |
| `zig-opt` | 1.066 | 1.061 – 1.070 | 1.061 | 1.070 | 2.651 | 56.2 |
| `go-opt` | 1.232 | 1.230 – 1.236 | 1.230 | 1.236 | 2.975 | 97.9 |
| `go` (témoin, non classé) | 1.233 | 1.230 – 1.248 | 1.230 | 1.248 | 2.978 | 99.8 |
| `csharp` (témoin, non classé) | 1.372 | 1.364 – 1.395 | 1.364 | 1.395 | 3.020 | 174.0 |
| `csharp-opt` | 1.374 | 1.365 – 1.403 | 1.365 | 1.403 | 3.017 | 173.9 |
| `zig` (témoin, non classé) | 1.412 | 1.410 – 1.414 | 1.410 | 1.414 | 3.653 | 80.1 |
| `java-opt` | 1.453 | 1.423 – 1.487 | 1.423 | 1.487 | 3.432 | 145.6 |
| `c-single` (témoin, non classé) | 1.556 | 1.539 – 1.570 | 1.539 | 1.570 | 1.550 | 38.0 |
| `nim-opt` | 1.572 | 1.563 – 1.575 | 1.563 | 1.575 | 3.477 | 103.0 |
| `nim` (témoin, non classé) | 1.599 | 1.598 – 1.603 | 1.598 | 1.603 | 3.931 | 115.2 |
| `rust-single` (témoin, non classé) | 1.667 | 1.647 – 1.690 | 1.647 | 1.690 | 1.661 | 38.2 |
| `java` (témoin, non classé) | 1.669 | 1.646 – 1.863 | 1.646 | 1.863 | 3.953 | 183.9 |
| `tenor-opt` | 1.880 | 1.868 – 1.883 | 1.868 | 1.883 | 5.143 | 51.3 |
| `tenor` (témoin, non classé) | 1.882 | 1.877 – 1.960 | 1.877 | 1.960 | 5.151 | 51.2 |
| `go-single` (témoin, non classé) | 2.092 | 2.079 – 2.121 | 2.079 | 2.121 | 2.161 | 91.2 |
| `csharp-single` (témoin, non classé) | 2.138 | 2.123 – 2.152 | 2.123 | 2.152 | 2.143 | 124.6 |
| `java-single` (témoin, non classé) | 2.173 | 2.162 – 2.217 | 2.162 | 2.217 | 2.455 | 130.7 |
| `tenor-single` (témoin, non classé) | 2.233 | 2.207 – 2.258 | 2.207 | 2.258 | 2.225 | 50.5 |
| `zig-single` (témoin, non classé) | 2.418 | 2.393 – 2.459 | 2.393 | 2.459 | 2.410 | 61.3 |
| `nim-single` (témoin, non classé) | 2.824 | 2.814 – 2.862 | 2.814 | 2.862 | 2.814 | 79.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.894 | 0.889 – 0.899 | conforme |
| `c-opt` | `c` | 0.911 | 0.888 – 0.944 | conforme |
| `csharp-opt` | `csharp` | 1.001 | 0.982 – 1.006 | copie justifiée : copy of csharp (multi); blocks taken one by one 1.00 x the multi, AggressiveInlining -0.4 % (JOURNAL.md, opt table) |
| `go-opt` | `go` | 0.979 | 0.958 – 1.002 | copie justifiée : copy of go (multi); blocks taken one by one 0.99 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.751 | 0.656 – 0.753 | conforme |
| `nim-opt` | `nim` | 0.879 | 0.871 – 0.893 | conforme |
| `tenor-opt` | `tenor` | 0.997 | 0.973 – 1.006 | copie justifiée : copy of tenor (multi); blocks taken one by one 1.00 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.529 | 0.521 – 0.551 | conforme |
