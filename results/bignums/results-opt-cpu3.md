6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 10007271244463186398).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 3.370 | 3.369 – 3.723 | 3.369 | 3.723 | 3.828 | 2.4 |
| `c-opt` | 3.375 | 3.375 – 3.377 | 3.375 | 3.377 | 3.833 | 2.4 |
| `java-opt` | 3.736 | 3.672 – 3.814 | 3.672 | 3.814 | 5.677 | 56.3 |
| `go-opt` | 3.786 | 3.785 – 3.789 | 3.785 | 3.789 | 4.917 | 6.4 |
| `c-single` (témoin, non classé) | 3.824 | 3.823 – 3.826 | 3.823 | 3.826 | 3.813 | 2.2 |
| `rust-single` (témoin, non classé) | 3.833 | 3.832 – 3.838 | 3.832 | 3.838 | 3.822 | 2.2 |
| `zig-opt` | 3.843 | 3.842 – 3.844 | 3.842 | 3.844 | 3.832 | 2.3 |
| `zig-single` (témoin, non classé) | 3.843 | 3.841 – 3.921 | 3.841 | 3.921 | 3.832 | 2.3 |
| `csharp-opt` | 4.148 | 4.114 – 4.172 | 4.114 | 4.172 | 5.517 | 38.6 |
| `nim-opt` | 4.291 | 4.286 – 4.316 | 4.286 | 4.316 | 4.280 | 2.3 |
| `nim-single` (témoin, non classé) | 4.294 | 4.288 – 4.336 | 4.288 | 4.336 | 4.282 | 2.3 |
| `tenor-opt` | 4.803 | 4.801 – 4.819 | 4.801 | 4.819 | 5.874 | 3.3 |
| `java-single` (témoin, non classé) | 4.919 | 4.912 – 4.921 | 4.912 | 4.921 | 5.480 | 51.1 |
| `go-single` (témoin, non classé) | 4.920 | 4.919 – 4.924 | 4.919 | 4.924 | 4.919 | 6.3 |
| `csharp-single` (témoin, non classé) | 5.188 | 5.167 – 5.205 | 5.167 | 5.205 | 5.241 | 38.2 |
| `tenor-single` (témoin, non classé) | 6.106 | 6.105 – 6.108 | 6.105 | 6.108 | 6.089 | 2.9 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.943 | 0.906 – 0.995 | conforme |
| `c-opt` | `c-single` | 0.976 | 0.916 – 0.992 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `csharp-opt` | `csharp-single` | 0.810 | 0.806 – 0.816 | conforme |
| `go-opt` | `go-single` | 0.787 | 0.726 – 0.810 | conforme |
| `java-opt` | `java-single` | 0.840 | 0.827 – 0.855 | conforme |
| `nim-opt` | `nim-single` | 1.010 | 0.972 – 1.078 | copie justifiée : copy of nim-single; four computations on two threads 1.05 x the single's memory x time, bench of v1.10 (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor-single` | 0.887 | 0.864 – 0.902 | conforme |
| `zig-opt` | `zig-single` | 1.005 | 0.995 – 1.005 | copie justifiée : copy of zig-single; four computations on two threads 1.07 x the single's memory x time, bench of v1.10 (JOURNAL.md, opt table) |
