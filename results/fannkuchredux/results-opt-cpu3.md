6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 18309578021129184848).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.843 | 0.842 – 0.848 | 0.842 | 0.848 | 2.507 | 2.8 |
| `tenor` (témoin, non classé) | 0.844 | 0.843 – 0.846 | 0.843 | 0.846 | 2.509 | 2.8 |
| `zig-opt` | 1.729 | 1.729 – 1.730 | 1.729 | 1.730 | 5.159 | 3.2 |
| `rust` (témoin, non classé) | 1.741 | 1.739 – 1.743 | 1.739 | 1.743 | 5.125 | 2.4 |
| `rust-opt` | 1.744 | 1.741 – 1.745 | 1.741 | 1.745 | 5.132 | 2.4 |
| `c` (témoin, non classé) | 1.766 | 1.764 – 1.774 | 1.764 | 1.774 | 5.208 | 2.4 |
| `c-opt` | 1.773 | 1.766 – 1.778 | 1.766 | 1.778 | 5.225 | 2.4 |
| `nim` (témoin, non classé) | 1.819 | 1.818 – 1.820 | 1.818 | 1.820 | 5.336 | 2.4 |
| `nim-opt` | 1.820 | 1.819 – 1.821 | 1.819 | 1.821 | 5.337 | 2.4 |
| `zig` (témoin, non classé) | 1.821 | 1.820 – 1.824 | 1.820 | 1.824 | 5.343 | 3.1 |
| `go` (témoin, non classé) | 1.923 | 1.920 – 1.926 | 1.920 | 1.926 | 5.661 | 2.1 |
| `go-opt` | 1.923 | 1.921 – 1.924 | 1.921 | 1.924 | 5.661 | 2.1 |
| `csharp-opt` | 2.290 | 2.210 – 2.505 | 2.210 | 2.505 | 6.683 | 33.5 |
| `java-opt` | 2.385 | 2.352 – 2.421 | 2.352 | 2.421 | 6.971 | 44.8 |
| `java` (témoin, non classé) | 2.642 | 2.174 – 2.683 | 2.174 | 2.683 | 7.623 | 43.5 |
| `tenor-single` (témoin, non classé) | 2.665 | 2.663 – 2.674 | 2.663 | 2.674 | 2.657 | 2.7 |
| `csharp` (témoin, non classé) | 2.697 | 2.690 – 2.736 | 2.690 | 2.736 | 6.901 | 33.2 |
| `rust-single` (témoin, non classé) | 4.919 | 4.891 – 5.653 | 4.891 | 5.653 | 4.904 | 2.1 |
| `zig-single` (témoin, non classé) | 5.046 | 5.040 – 5.055 | 5.040 | 5.055 | 5.031 | 2.2 |
| `c-single` (témoin, non classé) | 5.190 | 5.172 – 5.249 | 5.172 | 5.249 | 5.174 | 2.2 |
| `go-single` (témoin, non classé) | 5.520 | 5.519 – 5.523 | 5.519 | 5.523 | 5.517 | 2.1 |
| `csharp-single` (témoin, non classé) | 6.446 | 6.443 – 6.453 | 6.443 | 6.453 | 6.430 | 34.7 |
| `nim-single` (témoin, non classé) | 6.943 | 6.888 – 6.953 | 6.888 | 6.953 | 6.923 | 2.1 |
| `java-single` (témoin, non classé) | 7.238 | 6.141 – 7.361 | 6.141 | 7.361 | 7.316 | 41.7 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.002 | 1.000 – 1.002 | copie justifiée : copy of rust (multi); dynamic blocks 0.98 x the multi, no other family applies (JOURNAL.md, opt table) |
| `c-opt` | `c` | 1.004 | 0.998 – 1.006 | copie justifiée : copy of c (multi); dynamic blocks 1.02 x the multi, no other family applies (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 0.849 | 0.824 – 0.899 | conforme |
| `go-opt` | `go` | 1.000 | 0.998 – 1.001 | copie justifiée : copy of go (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.903 | 0.890 – 0.988 | conforme |
| `nim-opt` | `nim` | 1.000 | 1.000 – 1.001 | copie justifiée : copy of nim (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 0.999 | 0.996 – 1.002 | copie justifiée : copy of tenor (multi); dynamic blocks 1.00 x the multi with tenorc 2026.12.41, arrays on the stack 2 x slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.949 | 0.949 – 0.950 | conforme |
