6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 17490071774804578704).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor` (témoin, non classé) | 0.842 | 0.841 – 0.844 | 0.841 | 0.844 | 2.504 | 2.8 |
| `tenor-opt` | 0.842 | 0.841 – 0.846 | 0.841 | 0.846 | 2.504 | 2.8 |
| `zig-opt` | 1.728 | 1.727 – 1.728 | 1.727 | 1.728 | 5.157 | 3.2 |
| `rust` (témoin, non classé) | 1.740 | 1.738 – 1.743 | 1.738 | 1.743 | 5.126 | 2.4 |
| `rust-opt` | 1.742 | 1.740 – 1.744 | 1.740 | 1.744 | 5.130 | 2.4 |
| `c` (témoin, non classé) | 1.768 | 1.762 – 1.775 | 1.762 | 1.775 | 5.215 | 2.4 |
| `c-opt` | 1.772 | 1.764 – 1.775 | 1.764 | 1.775 | 5.226 | 2.4 |
| `nim-opt` | 1.819 | 1.819 – 1.820 | 1.819 | 1.820 | 5.337 | 2.5 |
| `nim` (témoin, non classé) | 1.819 | 1.819 – 1.820 | 1.819 | 1.820 | 5.337 | 2.5 |
| `zig` (témoin, non classé) | 1.821 | 1.820 – 1.821 | 1.820 | 1.821 | 5.341 | 3.1 |
| `go` (témoin, non classé) | 1.920 | 1.919 – 1.924 | 1.919 | 1.924 | 5.659 | 2.1 |
| `go-opt` | 1.921 | 1.919 – 1.924 | 1.919 | 1.924 | 5.659 | 2.1 |
| `csharp-opt` | 2.287 | 2.284 – 2.327 | 2.284 | 2.327 | 6.689 | 33.7 |
| `java-opt` | 2.594 | 2.213 – 2.699 | 2.213 | 2.699 | 7.563 | 43.4 |
| `java` (témoin, non classé) | 2.619 | 2.166 – 2.630 | 2.166 | 2.630 | 7.545 | 43.5 |
| `tenor-single` (témoin, non classé) | 2.662 | 2.660 – 2.664 | 2.660 | 2.664 | 2.655 | 2.6 |
| `csharp` (témoin, non classé) | 2.690 | 2.673 – 2.693 | 2.673 | 2.693 | 6.887 | 33.1 |
| `rust-single` (témoin, non classé) | 4.903 | 4.887 – 4.936 | 4.887 | 4.936 | 4.890 | 2.1 |
| `zig-single` (témoin, non classé) | 5.040 | 5.035 – 5.048 | 5.035 | 5.048 | 5.028 | 2.1 |
| `c-single` (témoin, non classé) | 5.176 | 5.166 – 5.243 | 5.166 | 5.243 | 5.163 | 2.3 |
| `go-single` (témoin, non classé) | 5.515 | 5.514 – 5.517 | 5.514 | 5.517 | 5.515 | 2.1 |
| `java-single` (témoin, non classé) | 6.335 | 6.005 – 7.294 | 6.005 | 7.294 | 6.422 | 41.8 |
| `csharp-single` (témoin, non classé) | 6.439 | 6.438 – 6.447 | 6.438 | 6.447 | 6.427 | 34.7 |
| `nim-single` (témoin, non classé) | 6.944 | 6.924 – 6.945 | 6.924 | 6.945 | 6.928 | 2.2 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.988 | 0.981 – 1.032 | copie justifiée : copy of rust (multi); dynamic blocks 0.98 x the multi, no other family applies (JOURNAL.md, opt table) |
| `c-opt` | `c` | 0.994 | 0.932 – 1.022 | copie justifiée : copy of c (multi); dynamic blocks 1.02 x the multi, no other family applies (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 0.866 | 0.857 – 0.885 | conforme |
| `go-opt` | `go` | 1.001 | 0.999 – 1.030 | copie justifiée : copy of go (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.990 | 0.857 – 1.162 | copie justifiée : copy of java (multi); dynamic blocks 1.08 x the multi's memory x time, bench of v1.10, no other family applies (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 0.987 | 0.964 – 1.024 | copie justifiée : copy of nim (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 0.990 | 0.966 – 1.044 | copie justifiée : copy of tenor (multi); dynamic blocks 1.00 x the multi with tenorc 2026.12.41, arrays on the stack 2 x slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.958 | 0.956 – 0.976 | conforme |
