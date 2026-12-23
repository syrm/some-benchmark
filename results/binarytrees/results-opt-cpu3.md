6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 2320929686644535997).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.485 | 0.484 – 0.487 | 0.484 | 0.487 | 1.425 | 66.3 |
| `tenor-opt` | 0.514 | 0.513 – 0.518 | 0.513 | 0.518 | 1.515 | 66.6 |
| `zig-opt` | 0.615 | 0.614 – 0.616 | 0.614 | 0.616 | 1.800 | 114.9 |
| `java-opt` | 1.251 | 1.228 – 1.528 | 1.228 | 1.528 | 2.993 | 897.9 |
| `java` (témoin, non classé) | 1.254 | 1.224 – 1.291 | 1.224 | 1.291 | 3.044 | 920.9 |
| `nim-opt` | 1.842 | 1.838 – 1.845 | 1.838 | 1.845 | 5.407 | 132.5 |
| `nim` (témoin, non classé) | 2.197 | 2.195 – 2.200 | 2.195 | 2.200 | 5.955 | 148.7 |
| `java-single` (témoin, non classé) | 2.258 | 2.247 – 2.911 | 2.247 | 2.911 | 2.749 | 864.9 |
| `tenor` (témoin, non classé) | 2.686 | 2.682 – 2.693 | 2.682 | 2.693 | 7.715 | 42.8 |
| `tenor-single` (témoin, non classé) | 2.998 | 2.986 – 3.009 | 2.986 | 3.009 | 2.990 | 34.8 |
| `go-opt` | 4.460 | 4.448 – 4.488 | 4.448 | 4.488 | 12.928 | 103.5 |
| `go` (témoin, non classé) | 4.486 | 4.472 – 4.574 | 4.472 | 4.574 | 12.986 | 99.9 |
| `c` (témoin, non classé) | 4.667 | 4.663 – 4.669 | 4.663 | 4.669 | 13.254 | 114.0 |
| `zig` (témoin, non classé) | 4.819 | 4.817 – 4.821 | 4.817 | 4.821 | 13.692 | 115.1 |
| `nim-single` (témoin, non classé) | 5.692 | 5.585 – 5.725 | 5.585 | 5.725 | 5.677 | 116.0 |
| `rust` (témoin, non classé) | 5.877 | 5.873 – 5.885 | 5.873 | 5.885 | 16.629 | 81.9 |
| `rust-opt` | 5.885 | 5.872 – 5.889 | 5.872 | 5.889 | 16.645 | 82.0 |
| `csharp-single` (témoin, non classé) | 6.269 | 6.074 – 6.325 | 6.074 | 6.325 | 6.578 | 213.2 |
| `csharp-opt` | 6.354 | 6.286 – 6.375 | 6.286 | 6.375 | 6.660 | 209.3 |
| `csharp` (témoin, non classé) | 6.657 | 6.609 – 6.811 | 6.609 | 6.811 | 9.161 | 455.6 |
| `go-single` (témoin, non classé) | 6.881 | 6.864 – 6.917 | 6.864 | 6.917 | 13.527 | 64.1 |
| `c-single` (témoin, non classé) | 9.192 | 9.177 – 9.200 | 9.177 | 9.200 | 9.169 | 66.3 |
| `zig-single` (témoin, non classé) | 9.633 | 9.622 – 9.663 | 9.622 | 9.663 | 9.608 | 66.2 |
| `rust-single` (témoin, non classé) | 12.804 | 12.781 – 12.817 | 12.781 | 12.817 | 12.762 | 66.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.002 | 0.997 – 1.003 | copie justifiée : copy of rust (multi); dynamic blocks 0.99 x the multi, no standard arena (JOURNAL.md, opt table) |
| `c-opt` | `c` | 0.060 | 0.060 – 0.061 | conforme |
| `csharp-opt` | `csharp-single` | 1.005 | 0.975 – 1.035 | copie justifiée : copy of csharp-single; the default GC stops every thread, multi 1.06 and opt 1.05 x the single (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 1.050 | 0.884 – 1.190 | copie justifiée : copy of go (multi); dynamic blocks 0.98 x, sync.Pool +64 % (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.968 | 0.822 – 1.530 | copie justifiée : copy of java (multi); atomic counter of blocks 1.05 and 1.07 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 0.746 | 0.744 – 0.748 | conforme |
| `tenor-opt` | `tenor-single` | 0.329 | 0.328 – 0.330 | conforme |
| `zig-opt` | `zig` | 0.127 | 0.127 – 0.128 | conforme |
