6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 10104049091809440789).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `nim-opt` | 1.800 | 1.792 – 1.817 | 1.792 | 1.817 | 4.539 | 279.4 |
| `rust-opt` | 2.566 | 2.478 – 2.786 | 2.478 | 2.786 | 6.754 | 187.2 |
| `go-opt` | 3.084 | 2.977 – 3.170 | 2.977 | 3.170 | 8.154 | 312.7 |
| `c-opt` | 3.684 | 3.677 – 3.704 | 3.677 | 3.704 | 9.984 | 172.3 |
| `nim-single` (témoin, non classé) | 4.203 | 4.181 – 4.218 | 4.181 | 4.218 | 4.189 | 215.2 |
| `java-opt` | 4.459 | 4.396 – 4.934 | 4.396 | 4.934 | 7.199 | 1128.8 |
| `zig-opt` | 4.811 | 4.586 – 4.908 | 4.586 | 4.908 | 12.094 | 243.5 |
| `tenor-opt` | 4.849 | 4.841 – 4.853 | 4.841 | 4.853 | 4.834 | 150.7 |
| `java-single` (témoin, non classé) | 4.866 | 4.398 – 4.947 | 4.398 | 4.947 | 7.845 | 1382.7 |
| `go-single` (témoin, non classé) | 4.925 | 4.815 – 5.065 | 4.815 | 5.065 | 8.179 | 258.0 |
| `rust-single` (témoin, non classé) | 5.304 | 4.808 – 5.317 | 4.808 | 5.317 | 5.286 | 174.9 |
| `zig-single` (témoin, non classé) | 5.748 | 5.721 – 5.770 | 5.721 | 5.770 | 5.730 | 261.9 |
| `c-single` (témoin, non classé) | 7.367 | 7.362 – 7.377 | 7.362 | 7.377 | 7.343 | 162.6 |
| `tenor-single` (témoin, non classé) | 7.975 | 7.667 – 7.994 | 7.667 | 7.994 | 7.948 | 221.8 |
| `csharp-opt` | 8.611 | 8.404 – 8.851 | 8.404 | 8.851 | 13.142 | 662.8 |
| `csharp-single` (témoin, non classé) | 10.332 | 10.166 – 10.493 | 10.166 | 10.493 | 11.657 | 740.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.517 | 0.502 – 0.614 | conforme |
| `c-opt` | `c-single` | 0.530 | 0.529 – 0.533 | conforme |
| `csharp-opt` | `csharp-single` | 0.738 | 0.652 – 0.846 | conforme |
| `go-opt` | `go-single` | 0.757 | 0.691 – 0.775 | conforme |
| `java-opt` | `java-single` | 0.747 | 0.584 – 1.281 | copie justifiée : copy of java-single; thread pool and early release 0.99 x the single, interval 0.64 to 1.23, bench of v1.10 (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.558 | 0.554 – 0.563 | conforme |
| `tenor-opt` | `tenor-single` | 0.413 | 0.412 – 0.422 | conforme |
| `zig-opt` | `zig-single` | 0.778 | 0.740 – 0.791 | conforme |
