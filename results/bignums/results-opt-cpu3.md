6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 1006480550895602300).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 3.364 | 3.363 – 3.364 | 3.363 | 3.364 | 3.823 | 2.4 |
| `c-opt` | 3.369 | 3.369 – 3.752 | 3.369 | 3.752 | 3.829 | 2.4 |
| `java-opt` | 3.745 | 3.691 – 3.786 | 3.691 | 3.786 | 5.702 | 58.0 |
| `go-opt` | 3.783 | 3.783 – 3.783 | 3.783 | 3.783 | 4.916 | 6.4 |
| `c-single` (témoin, non classé) | 3.820 | 3.819 – 3.895 | 3.819 | 3.895 | 3.811 | 2.2 |
| `rust-single` (témoin, non classé) | 3.826 | 3.826 – 3.878 | 3.826 | 3.878 | 3.818 | 2.3 |
| `zig-single` (témoin, non classé) | 3.838 | 3.837 – 3.838 | 3.837 | 3.838 | 3.829 | 2.3 |
| `zig-opt` | 3.838 | 3.837 – 3.838 | 3.837 | 3.838 | 3.829 | 2.3 |
| `csharp-opt` | 4.128 | 4.111 – 4.145 | 4.111 | 4.145 | 5.500 | 38.7 |
| `nim-opt` | 4.286 | 4.283 – 4.288 | 4.283 | 4.288 | 4.276 | 2.2 |
| `nim-single` (témoin, non classé) | 4.286 | 4.284 – 4.307 | 4.284 | 4.307 | 4.277 | 2.2 |
| `tenor-opt` | 4.798 | 4.798 – 4.801 | 4.798 | 4.801 | 5.872 | 3.3 |
| `go-single` (témoin, non classé) | 4.917 | 4.916 – 4.917 | 4.916 | 4.917 | 4.917 | 6.2 |
| `java-single` (témoin, non classé) | 4.917 | 4.910 – 5.010 | 4.910 | 5.010 | 5.481 | 51.0 |
| `csharp-single` (témoin, non classé) | 5.190 | 5.186 – 5.313 | 5.186 | 5.313 | 5.243 | 38.2 |
| `tenor-single` (témoin, non classé) | 6.102 | 6.100 – 6.102 | 6.100 | 6.102 | 6.089 | 2.9 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.916 | 0.909 – 0.963 | conforme |
| `c-opt` | `c-single` | 0.940 | 0.924 – 1.007 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `csharp-opt` | `csharp-single` | 0.805 | 0.794 – 0.811 | conforme |
| `go-opt` | `go-single` | 0.787 | 0.756 – 0.832 | conforme |
| `java-opt` | `java-single` | 0.866 | 0.827 – 0.880 | conforme |
| `nim-opt` | `nim-single` | 1.010 | 0.998 – 1.025 | copie justifiée : copy of nim-single; four computations on two threads 1.05 x the single's memory x time, bench of v1.10 (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor-single` | 0.893 | 0.848 – 0.905 | conforme |
| `zig-opt` | `zig-single` | 1.005 | 1.005 – 1.005 | copie justifiée : copy of zig-single; four computations on two threads 1.07 x the single's memory x time, bench of v1.10 (JOURNAL.md, opt table) |
