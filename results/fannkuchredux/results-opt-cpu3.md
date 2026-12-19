5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 17730523575675374882).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `tenor-opt` | 0.854 | – | 0.849 | 0.854 | 2.542 | 2.8 |
| `tenor` (témoin, non classé) | 0.888 | – | 0.886 | 0.891 | 2.638 | 2.7 |
| `zig-opt` | 1.729 | – | 1.729 | 1.730 | 5.159 | 3.2 |
| `rust` (témoin, non classé) | 1.741 | – | 1.739 | 1.742 | 5.125 | 2.4 |
| `rust-opt` | 1.742 | – | 1.740 | 1.744 | 5.128 | 2.4 |
| `c` (témoin, non classé) | 1.765 | – | 1.764 | 1.779 | 5.204 | 2.4 |
| `c-opt` | 1.774 | – | 1.764 | 1.777 | 5.231 | 2.4 |
| `nim` (témoin, non classé) | 1.819 | – | 1.819 | 1.820 | 5.337 | 2.5 |
| `nim-opt` | 1.820 | – | 1.819 | 1.823 | 5.339 | 2.4 |
| `zig` (témoin, non classé) | 1.822 | – | 1.820 | 1.822 | 5.343 | 3.1 |
| `go-opt` | 1.924 | – | 1.924 | 1.926 | 5.661 | 2.2 |
| `go` (témoin, non classé) | 1.925 | – | 1.922 | 1.928 | 5.661 | 2.1 |
| `csharp-opt` | 2.294 | – | 2.212 | 2.333 | 6.709 | 33.6 |
| `java-opt` | 2.364 | – | 2.335 | 2.406 | 6.925 | 44.8 |
| `java` (témoin, non classé) | 2.591 | – | 2.186 | 2.713 | 7.548 | 43.6 |
| `csharp` (témoin, non classé) | 2.693 | – | 2.688 | 2.701 | 6.902 | 33.2 |
| `tenor-single` (témoin, non classé) | 2.844 | – | 2.843 | 2.846 | 2.836 | 2.6 |
| `rust-single` (témoin, non classé) | 4.911 | – | 4.891 | 4.943 | 4.896 | 2.1 |
| `zig-single` (témoin, non classé) | 5.040 | – | 5.036 | 5.054 | 5.025 | 2.1 |
| `c-single` (témoin, non classé) | 5.171 | – | 5.166 | 5.213 | 5.155 | 2.2 |
| `go-single` (témoin, non classé) | 5.520 | – | 5.519 | 5.520 | 5.517 | 2.1 |
| `java-single` (témoin, non classé) | 6.236 | – | 6.004 | 7.372 | 6.303 | 41.7 |
| `csharp-single` (témoin, non classé) | 6.449 | – | 6.442 | 6.455 | 6.433 | 34.7 |
| `nim-single` (témoin, non classé) | 6.948 | – | 6.929 | 6.958 | 6.929 | 2.2 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.000 | 1.000 – 1.001 | copie justifiée : copy of rust (multi); dynamic blocks 0.98 x the multi, no other family applies (JOURNAL.md, opt table) |
| `c-opt` | `c` | 1.005 | 0.997 – 1.006 | copie justifiée : copy of c (multi); dynamic blocks 1.02 x the multi, no other family applies (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp` | 0.852 | 0.823 – 0.866 | conforme |
| `go-opt` | `go` | 0.999 | 0.999 – 1.001 | copie justifiée : copy of go (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.912 | 0.878 – 1.082 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `nim-opt` | `nim` | 1.001 | 1.000 – 1.001 | copie justifiée : copy of nim (multi); dynamic blocks 0.99 x the multi, no other family applies (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor` | 0.962 | 0.956 – 0.963 | conforme |
| `zig-opt` | `zig` | 0.949 | 0.949 – 0.950 | conforme |
