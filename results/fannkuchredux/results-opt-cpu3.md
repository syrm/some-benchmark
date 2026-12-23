6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 11665533392662163572).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.841 | 0.840 – 0.846 | 0.840 | 0.846 | 2.503 | 2.7 |
| `tenor` (témoin, non classé) | 0.842 | 0.840 – 0.846 | 0.840 | 0.846 | 2.507 | 2.8 |
| `zig-opt` | 1.727 | 1.726 – 1.727 | 1.726 | 1.727 | 5.157 | 3.2 |
| `rust` (témoin, non classé) | 1.740 | 1.738 – 1.742 | 1.738 | 1.742 | 5.126 | 2.4 |
| `rust-opt` | 1.741 | 1.737 – 1.744 | 1.737 | 1.744 | 5.130 | 2.4 |
| `c` (témoin, non classé) | 1.767 | 1.762 – 1.774 | 1.762 | 1.774 | 5.214 | 2.4 |
| `c-opt` | 1.771 | 1.763 – 1.776 | 1.763 | 1.776 | 5.228 | 2.4 |
| `nim` (témoin, non classé) | 1.818 | 1.818 – 1.819 | 1.818 | 1.819 | 5.336 | 2.4 |
| `nim-opt` | 1.819 | 1.818 – 1.819 | 1.818 | 1.819 | 5.337 | 2.5 |
| `zig` (témoin, non classé) | 1.820 | 1.819 – 1.821 | 1.819 | 1.821 | 5.342 | 3.1 |
| `go` (témoin, non classé) | 1.919 | 1.919 – 1.923 | 1.919 | 1.923 | 5.659 | 2.1 |
| `go-opt` | 1.922 | 1.919 – 1.923 | 1.919 | 1.923 | 5.659 | 2.1 |
| `csharp-opt` | 2.255 | 2.186 – 2.324 | 2.186 | 2.324 | 6.601 | 33.6 |
| `java-opt` | 2.598 | 2.200 – 2.647 | 2.200 | 2.647 | 7.544 | 43.6 |
| `java` (témoin, non classé) | 2.616 | 2.188 – 2.739 | 2.188 | 2.739 | 7.619 | 43.5 |
| `tenor-single` (témoin, non classé) | 2.661 | 2.659 – 2.663 | 2.659 | 2.663 | 2.655 | 2.7 |
| `csharp` (témoin, non classé) | 2.688 | 2.685 – 2.693 | 2.685 | 2.693 | 6.773 | 33.2 |
| `rust-single` (témoin, non classé) | 4.902 | 4.886 – 4.972 | 4.886 | 4.972 | 4.890 | 2.2 |
| `zig-single` (témoin, non classé) | 5.035 | 5.033 – 5.049 | 5.033 | 5.049 | 5.023 | 2.1 |
| `c-single` (témoin, non classé) | 5.195 | 5.175 – 5.244 | 5.175 | 5.244 | 5.183 | 2.2 |
| `go-single` (témoin, non classé) | 5.516 | 5.514 – 5.516 | 5.514 | 5.516 | 5.515 | 2.1 |
| `java-single` (témoin, non classé) | 6.377 | 6.123 – 7.295 | 6.123 | 7.295 | 6.451 | 41.7 |
| `csharp-single` (témoin, non classé) | 6.439 | 6.436 – 6.449 | 6.436 | 6.449 | 6.427 | 34.7 |
| `nim-single` (témoin, non classé) | 6.940 | 6.924 – 6.944 | 6.924 | 6.944 | 6.924 | 2.2 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.993 | 0.948 – 1.005 | copie justifiée : copy of rust (multi); dynamic blocks 0.98 x the multi, no other family applies (JOURNAL.md, opt table) |
| `c-opt` | `c` | 0.995 | 0.955 – 1.068 | copie justifiée : copy of c (multi); dynamic blocks 1.02 x the multi, no other family applies (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 0.850 | 0.823 – 0.868 | conforme |
| `go-opt` | `go` | 0.999 | 0.985 – 1.000 | copie justifiée : copy of go (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.999 | 0.824 – 1.077 | copie justifiée : copy of java (multi); dynamic blocks 1.08 x the multi's memory x time, bench of v1.10, no other family applies (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 1.009 | 0.986 – 1.040 | copie justifiée : copy of nim (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 0.992 | 0.965 – 1.041 | copie justifiée : copy of tenor (multi); dynamic blocks 1.00 x the multi with tenorc 2026.12.41, arrays on the stack 2 x slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.958 | 0.958 – 0.977 | conforme |
