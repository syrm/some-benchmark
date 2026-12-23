6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 7039231240516492473).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.805 | 0.799 – 0.806 | 0.799 | 0.806 | 2.180 | 43.0 |
| `rust-opt` | 0.827 | 0.823 – 0.831 | 0.823 | 0.831 | 2.220 | 42.2 |
| `c` (témoin, non classé) | 0.901 | 0.897 – 0.904 | 0.897 | 0.904 | 2.453 | 42.3 |
| `rust` (témoin, non classé) | 0.920 | 0.918 – 0.922 | 0.918 | 0.922 | 2.476 | 42.3 |
| `zig-opt` | 1.062 | 1.059 – 1.069 | 1.059 | 1.069 | 2.645 | 57.8 |
| `go` (témoin, non classé) | 1.232 | 1.224 – 1.240 | 1.224 | 1.240 | 2.974 | 98.3 |
| `go-opt` | 1.233 | 1.227 – 1.246 | 1.227 | 1.246 | 2.977 | 100.5 |
| `csharp-opt` | 1.371 | 1.365 – 1.391 | 1.365 | 1.391 | 3.013 | 173.9 |
| `csharp` (témoin, non classé) | 1.371 | 1.364 – 1.408 | 1.364 | 1.408 | 3.012 | 173.8 |
| `zig` (témoin, non classé) | 1.410 | 1.404 – 1.412 | 1.404 | 1.412 | 3.640 | 80.0 |
| `java-opt` | 1.435 | 1.400 – 1.457 | 1.400 | 1.457 | 3.389 | 149.3 |
| `c-single` (témoin, non classé) | 1.533 | 1.520 – 1.544 | 1.520 | 1.544 | 1.526 | 38.0 |
| `nim-opt` | 1.557 | 1.552 – 1.568 | 1.552 | 1.568 | 3.452 | 102.8 |
| `nim` (témoin, non classé) | 1.596 | 1.589 – 1.602 | 1.589 | 1.602 | 3.921 | 114.4 |
| `rust-single` (témoin, non classé) | 1.637 | 1.630 – 1.660 | 1.630 | 1.660 | 1.630 | 38.3 |
| `java` (témoin, non classé) | 1.709 | 1.604 – 1.875 | 1.604 | 1.875 | 4.046 | 182.4 |
| `tenor-opt` | 1.886 | 1.859 – 1.937 | 1.859 | 1.937 | 5.164 | 50.9 |
| `tenor` (témoin, non classé) | 1.937 | 1.884 – 1.961 | 1.884 | 1.961 | 5.194 | 50.9 |
| `go-single` (témoin, non classé) | 2.080 | 2.065 – 2.099 | 2.065 | 2.099 | 2.143 | 91.2 |
| `csharp-single` (témoin, non classé) | 2.121 | 2.100 – 2.133 | 2.100 | 2.133 | 2.123 | 124.7 |
| `java-single` (témoin, non classé) | 2.185 | 2.161 – 2.212 | 2.161 | 2.212 | 2.474 | 148.2 |
| `tenor-single` (témoin, non classé) | 2.222 | 2.201 – 2.240 | 2.201 | 2.240 | 2.213 | 50.5 |
| `zig-single` (témoin, non classé) | 2.397 | 2.375 – 2.405 | 2.375 | 2.405 | 2.387 | 61.3 |
| `nim-single` (témoin, non classé) | 2.807 | 2.790 – 2.837 | 2.790 | 2.837 | 2.796 | 79.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.897 | 0.891 – 0.901 | conforme |
| `c-opt` | `c` | 0.907 | 0.892 – 0.944 | conforme |
| `csharp-opt` | `csharp` | 0.999 | 0.987 – 1.012 | copie justifiée : copy of csharp (multi); blocks taken one by one 1.00 x the multi, AggressiveInlining -0.4 % (JOURNAL.md, opt table) |
| `go-opt` | `go` | 1.019 | 0.909 – 1.071 | copie justifiée : copy of go (multi); blocks taken one by one 0.99 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.703 | 0.649 – 0.746 | conforme |
| `nim-opt` | `nim` | 0.878 | 0.861 – 0.890 | conforme |
| `tenor-opt` | `tenor` | 0.965 | 0.951 – 1.019 | copie justifiée : copy of tenor (multi); blocks taken one by one 1.00 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.544 | 0.526 – 0.558 | conforme |
