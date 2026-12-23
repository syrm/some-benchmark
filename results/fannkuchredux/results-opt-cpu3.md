6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 9233533355262384993).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor` (témoin, non classé) | 0.843 | 0.842 – 0.845 | 0.842 | 0.845 | 2.505 | 2.8 |
| `tenor-opt` | 0.844 | 0.842 – 0.845 | 0.842 | 0.845 | 2.506 | 2.8 |
| `zig-opt` | 1.729 | 1.729 – 1.729 | 1.729 | 1.729 | 5.159 | 3.2 |
| `rust-opt` | 1.742 | 1.739 – 1.746 | 1.739 | 1.746 | 5.125 | 2.4 |
| `rust` (témoin, non classé) | 1.743 | 1.740 – 1.746 | 1.740 | 1.746 | 5.133 | 2.4 |
| `c` (témoin, non classé) | 1.770 | 1.765 – 1.780 | 1.765 | 1.780 | 5.220 | 2.4 |
| `c-opt` | 1.773 | 1.766 – 1.779 | 1.766 | 1.779 | 5.231 | 2.4 |
| `nim` (témoin, non classé) | 1.819 | 1.819 – 1.820 | 1.819 | 1.820 | 5.337 | 2.5 |
| `nim-opt` | 1.820 | 1.819 – 1.823 | 1.819 | 1.823 | 5.337 | 2.4 |
| `zig` (témoin, non classé) | 1.821 | 1.820 – 1.822 | 1.820 | 1.822 | 5.341 | 3.1 |
| `go` (témoin, non classé) | 1.922 | 1.920 – 1.926 | 1.920 | 1.926 | 5.662 | 2.1 |
| `go-opt` | 1.923 | 1.920 – 1.928 | 1.920 | 1.928 | 5.662 | 2.1 |
| `csharp-opt` | 2.254 | 2.202 – 2.506 | 2.202 | 2.506 | 6.590 | 33.5 |
| `java` (témoin, non classé) | 2.460 | 2.173 – 2.689 | 2.173 | 2.689 | 7.106 | 43.5 |
| `java-opt` | 2.609 | 2.141 – 2.686 | 2.141 | 2.686 | 7.575 | 43.5 |
| `tenor-single` (témoin, non classé) | 2.665 | 2.662 – 2.666 | 2.662 | 2.666 | 2.657 | 2.7 |
| `csharp` (témoin, non classé) | 2.702 | 2.689 – 2.719 | 2.689 | 2.719 | 6.854 | 33.2 |
| `rust-single` (témoin, non classé) | 4.896 | 4.890 – 4.965 | 4.890 | 4.965 | 4.882 | 2.2 |
| `zig-single` (témoin, non classé) | 5.049 | 5.036 – 5.057 | 5.036 | 5.057 | 5.034 | 2.2 |
| `c-single` (témoin, non classé) | 5.200 | 5.177 – 5.241 | 5.177 | 5.241 | 5.184 | 2.2 |
| `go-single` (témoin, non classé) | 5.520 | 5.518 – 5.521 | 5.518 | 5.521 | 5.517 | 2.1 |
| `csharp-single` (témoin, non classé) | 6.448 | 6.443 – 6.534 | 6.443 | 6.534 | 6.433 | 34.7 |
| `java-single` (témoin, non classé) | 6.834 | 6.233 – 7.366 | 6.233 | 7.366 | 6.905 | 41.9 |
| `nim-single` (témoin, non classé) | 6.949 | 6.941 – 6.956 | 6.941 | 6.956 | 6.930 | 2.1 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.992 | 0.975 – 1.019 | copie justifiée : copy of rust (multi); dynamic blocks 0.98 x the multi, no other family applies (JOURNAL.md, opt table) |
| `c-opt` | `c` | 1.009 | 0.999 – 1.026 | copie justifiée : copy of c (multi); dynamic blocks 1.02 x the multi, no other family applies (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 0.843 | 0.822 – 0.900 | conforme |
| `go-opt` | `go` | 1.001 | 1.000 – 1.017 | copie justifiée : copy of go (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `java-opt` | `java` | 1.057 | 0.828 – 1.205 | copie justifiée : copy of java (multi); dynamic blocks 1.08 x the multi's memory x time, bench of v1.10, no other family applies (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 0.990 | 0.981 – 1.000 | copie justifiée : copy of nim (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 1.014 | 0.986 – 1.042 | copie justifiée : copy of tenor (multi); dynamic blocks 1.00 x the multi with tenorc 2026.12.41, arrays on the stack 2 x slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.958 | 0.949 – 0.958 | conforme |
