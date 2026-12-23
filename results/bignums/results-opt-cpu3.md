6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 3050740724448961966).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 3.365 | 3.365 – 3.370 | 3.365 | 3.370 | 3.825 | 2.4 |
| `c-opt` | 3.372 | 3.370 – 3.376 | 3.370 | 3.376 | 3.830 | 2.4 |
| `java-opt` | 3.769 | 3.716 – 3.785 | 3.716 | 3.785 | 5.699 | 57.2 |
| `go-opt` | 3.784 | 3.783 – 3.784 | 3.783 | 3.784 | 4.916 | 6.4 |
| `c-single` (témoin, non classé) | 3.820 | 3.819 – 3.821 | 3.819 | 3.821 | 3.811 | 2.3 |
| `rust-single` (témoin, non classé) | 3.827 | 3.827 – 3.917 | 3.827 | 3.917 | 3.818 | 2.3 |
| `zig-single` (témoin, non classé) | 3.838 | 3.838 – 3.850 | 3.838 | 3.850 | 3.829 | 2.3 |
| `zig-opt` | 3.838 | 3.838 – 3.840 | 3.838 | 3.840 | 3.829 | 2.3 |
| `csharp-opt` | 4.131 | 4.112 – 4.146 | 4.112 | 4.146 | 5.500 | 38.6 |
| `nim-opt` | 4.286 | 4.283 – 4.301 | 4.283 | 4.301 | 4.276 | 2.2 |
| `nim-single` (témoin, non classé) | 4.301 | 4.284 – 4.344 | 4.284 | 4.344 | 4.291 | 2.2 |
| `tenor-opt` | 4.799 | 4.799 – 4.799 | 4.799 | 4.799 | 5.872 | 3.2 |
| `java-single` (témoin, non classé) | 4.917 | 4.913 – 4.943 | 4.913 | 4.943 | 5.477 | 51.0 |
| `go-single` (témoin, non classé) | 4.918 | 4.916 – 4.918 | 4.916 | 4.918 | 4.917 | 6.1 |
| `csharp-single` (témoin, non classé) | 5.192 | 5.185 – 5.192 | 5.185 | 5.192 | 5.242 | 38.1 |
| `tenor-single` (témoin, non classé) | 6.103 | 6.102 – 6.106 | 6.102 | 6.106 | 6.089 | 2.9 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.917 | 0.899 – 0.959 | conforme |
| `c-opt` | `c-single` | 0.936 | 0.919 – 0.990 | conforme |
| `csharp-opt` | `csharp-single` | 0.806 | 0.801 – 0.809 | conforme |
| `go-opt` | `go-single` | 0.811 | 0.771 – 0.849 | conforme |
| `java-opt` | `java-single` | 0.856 | 0.835 – 0.874 | conforme |
| `nim-opt` | `nim-single` | 1.005 | 0.957 – 1.032 | copie justifiée : copy of nim-single; four computations on two threads 1.05 x the single's memory x time, bench of v1.10 (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor-single` | 0.853 | 0.828 – 0.897 | conforme |
| `zig-opt` | `zig-single` | 1.005 | 1.002 – 1.005 | copie justifiée : copy of zig-single; four computations on two threads 1.07 x the single's memory x time, bench of v1.10 (JOURNAL.md, opt table) |
