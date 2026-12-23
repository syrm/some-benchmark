6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 14394071528722254863).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.468 | 0.467 – 0.469 | 0.467 | 0.469 | 1.372 | 66.3 |
| `tenor-opt` | 0.508 | 0.483 – 0.544 | 0.483 | 0.544 | 1.489 | 66.7 |
| `zig-opt` | 0.613 | 0.612 – 0.615 | 0.612 | 0.615 | 1.792 | 114.9 |
| `java-opt` | 1.276 | 1.201 – 1.547 | 1.201 | 1.547 | 3.020 | 890.9 |
| `java` (témoin, non classé) | 1.310 | 1.213 – 1.540 | 1.213 | 1.540 | 3.196 | 1054.5 |
| `nim-opt` | 1.785 | 1.772 – 1.807 | 1.772 | 1.807 | 5.238 | 132.5 |
| `nim` (témoin, non classé) | 2.167 | 2.147 – 2.185 | 2.147 | 2.185 | 5.826 | 148.8 |
| `java-single` (témoin, non classé) | 2.254 | 2.220 – 2.447 | 2.220 | 2.447 | 2.747 | 859.1 |
| `tenor` (témoin, non classé) | 2.683 | 2.625 – 2.704 | 2.625 | 2.704 | 7.657 | 42.8 |
| `tenor-single` (témoin, non classé) | 2.994 | 2.983 – 3.023 | 2.983 | 3.023 | 2.985 | 34.8 |
| `go-opt` | 4.475 | 4.447 – 4.506 | 4.447 | 4.506 | 12.980 | 99.3 |
| `go` (témoin, non classé) | 4.476 | 4.438 – 4.501 | 4.438 | 4.501 | 12.958 | 100.1 |
| `c` (témoin, non classé) | 4.581 | 4.570 – 4.595 | 4.570 | 4.595 | 12.959 | 114.0 |
| `zig` (témoin, non classé) | 4.760 | 4.752 – 4.763 | 4.752 | 4.763 | 13.458 | 115.1 |
| `nim-single` (témoin, non classé) | 5.595 | 5.591 – 5.604 | 5.591 | 5.604 | 5.577 | 116.0 |
| `rust-opt` | 5.880 | 5.874 – 5.887 | 5.874 | 5.887 | 16.634 | 82.0 |
| `rust` (témoin, non classé) | 5.883 | 5.873 – 5.890 | 5.873 | 5.890 | 16.627 | 81.9 |
| `csharp-single` (témoin, non classé) | 6.184 | 6.043 – 6.302 | 6.043 | 6.302 | 6.479 | 209.8 |
| `csharp-opt` | 6.240 | 6.119 – 6.406 | 6.119 | 6.406 | 6.543 | 209.3 |
| `csharp` (témoin, non classé) | 6.562 | 6.462 – 6.655 | 6.462 | 6.655 | 9.058 | 451.9 |
| `go-single` (témoin, non classé) | 6.879 | 6.858 – 6.972 | 6.858 | 6.972 | 13.502 | 62.6 |
| `c-single` (témoin, non classé) | 9.202 | 9.185 – 9.212 | 9.185 | 9.212 | 9.174 | 66.2 |
| `zig-single` (témoin, non classé) | 9.635 | 9.616 – 9.690 | 9.616 | 9.690 | 9.606 | 66.3 |
| `rust-single` (témoin, non classé) | 12.784 | 12.766 – 12.823 | 12.766 | 12.823 | 12.737 | 66.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.000 | 0.999 – 1.002 | copie justifiée : copy of rust (multi); dynamic blocks 0.99 x the multi, no standard arena (JOURNAL.md, opt table) |
| `c-opt` | `c` | 0.059 | 0.059 – 0.060 | conforme |
| `csharp-opt` | `csharp-single` | 1.003 | 0.967 – 1.082 | copie justifiée : copy of csharp-single; the default GC stops every thread, multi 1.06 and opt 1.05 x the single (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 1.026 | 0.894 – 1.116 | copie justifiée : copy of go (multi); dynamic blocks 0.98 x, sync.Pool +64 % (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.822 | 0.728 – 1.391 | copie justifiée : copy of java (multi); atomic counter of blocks 1.05 and 1.07 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 0.733 | 0.724 – 0.744 | conforme |
| `tenor-opt` | `tenor-single` | 0.325 | 0.309 – 0.341 | conforme |
| `zig-opt` | `zig` | 0.129 | 0.128 – 0.129 | conforme |
