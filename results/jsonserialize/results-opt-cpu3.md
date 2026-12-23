6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 4918705385693886969).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `nim-opt` | 1.801 | 1.798 – 1.815 | 1.798 | 1.815 | 4.547 | 279.3 |
| `rust-opt` | 2.794 | 2.564 – 2.825 | 2.564 | 2.825 | 7.055 | 185.2 |
| `go-opt` | 3.038 | 2.923 – 3.150 | 2.923 | 3.150 | 8.048 | 316.5 |
| `c-opt` | 3.685 | 3.672 – 3.692 | 3.672 | 3.692 | 9.986 | 172.4 |
| `nim-single` (témoin, non classé) | 4.204 | 4.185 – 4.215 | 4.185 | 4.215 | 4.192 | 215.2 |
| `java-single` (témoin, non classé) | 4.765 | 4.435 – 4.931 | 4.435 | 4.931 | 7.674 | 1338.3 |
| `zig-opt` | 4.828 | 4.580 – 4.853 | 4.580 | 4.853 | 12.128 | 243.5 |
| `tenor-opt` | 4.848 | 4.837 – 4.861 | 4.837 | 4.861 | 4.834 | 150.7 |
| `java-opt` | 4.900 | 4.478 – 5.071 | 4.478 | 5.071 | 7.717 | 1447.6 |
| `go-single` (témoin, non classé) | 4.935 | 4.879 – 4.966 | 4.879 | 4.966 | 8.238 | 258.0 |
| `rust-single` (témoin, non classé) | 5.291 | 5.275 – 5.323 | 5.275 | 5.323 | 5.274 | 174.9 |
| `zig-single` (témoin, non classé) | 5.732 | 5.542 – 5.743 | 5.542 | 5.743 | 5.714 | 262.0 |
| `c-single` (témoin, non classé) | 7.369 | 7.364 – 7.379 | 7.364 | 7.379 | 7.346 | 162.7 |
| `tenor-single` (témoin, non classé) | 7.985 | 7.964 – 7.994 | 7.964 | 7.994 | 7.958 | 221.8 |
| `csharp-opt` | 8.624 | 8.264 – 8.805 | 8.264 | 8.805 | 13.009 | 728.8 |
| `csharp-single` (témoin, non classé) | 10.328 | 10.032 – 10.466 | 10.032 | 10.466 | 11.682 | 742.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.561 | 0.539 – 0.566 | conforme |
| `c-opt` | `c-single` | 0.530 | 0.528 – 0.531 | conforme |
| `csharp-opt` | `csharp-single` | 0.821 | 0.768 – 0.929 | conforme |
| `go-opt` | `go-single` | 0.760 | 0.703 – 0.788 | conforme |
| `java-opt` | `java-single` | 1.109 | 0.748 – 1.597 | copie justifiée : copy of java-single; thread pool and early release 0.99 x the single, interval 0.64 to 1.23, bench of v1.10 (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.557 | 0.555 – 0.561 | conforme |
| `tenor-opt` | `tenor-single` | 0.413 | 0.412 – 0.415 | conforme |
| `zig-opt` | `zig-single` | 0.783 | 0.760 – 0.814 | conforme |
