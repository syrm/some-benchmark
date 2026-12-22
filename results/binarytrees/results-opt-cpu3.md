6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 16932255520446282529).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.470 | 0.467 – 0.476 | 0.467 | 0.476 | 1.377 | 66.3 |
| `tenor-opt` | 0.532 | 0.484 – 0.536 | 0.484 | 0.536 | 1.558 | 66.6 |
| `zig-opt` | 0.615 | 0.609 – 0.616 | 0.609 | 0.616 | 1.796 | 114.8 |
| `java-opt` | 1.215 | 1.199 – 1.497 | 1.199 | 1.497 | 2.942 | 891.5 |
| `java` (témoin, non classé) | 1.283 | 1.215 – 1.588 | 1.215 | 1.588 | 3.140 | 1052.9 |
| `nim-opt` | 1.780 | 1.768 – 1.783 | 1.768 | 1.783 | 5.219 | 132.5 |
| `nim` (témoin, non classé) | 2.162 | 2.129 – 2.179 | 2.129 | 2.179 | 5.817 | 148.8 |
| `java-single` (témoin, non classé) | 2.324 | 2.221 – 2.886 | 2.221 | 2.886 | 2.805 | 949.6 |
| `tenor` (témoin, non classé) | 2.672 | 2.640 – 2.700 | 2.640 | 2.700 | 7.603 | 42.7 |
| `tenor-single` (témoin, non classé) | 2.984 | 2.972 – 3.004 | 2.972 | 3.004 | 2.974 | 34.8 |
| `go-opt` | 4.490 | 4.477 – 4.523 | 4.477 | 4.523 | 12.994 | 110.6 |
| `go` (témoin, non classé) | 4.495 | 4.472 – 4.509 | 4.472 | 4.509 | 13.012 | 102.1 |
| `c` (témoin, non classé) | 4.580 | 4.568 – 4.604 | 4.568 | 4.604 | 12.966 | 114.0 |
| `zig` (témoin, non classé) | 4.763 | 4.743 – 4.768 | 4.743 | 4.768 | 13.473 | 115.1 |
| `nim-single` (témoin, non classé) | 5.589 | 5.584 – 5.617 | 5.584 | 5.617 | 5.571 | 116.0 |
| `rust-opt` | 5.879 | 5.870 – 5.904 | 5.870 | 5.904 | 16.617 | 82.0 |
| `rust` (témoin, non classé) | 5.881 | 5.876 – 5.892 | 5.876 | 5.892 | 16.635 | 82.0 |
| `csharp-single` (témoin, non classé) | 6.154 | 6.048 – 6.215 | 6.048 | 6.215 | 6.453 | 209.3 |
| `csharp-opt` | 6.160 | 6.126 – 6.284 | 6.126 | 6.284 | 6.462 | 210.5 |
| `csharp` (témoin, non classé) | 6.571 | 6.526 – 6.664 | 6.526 | 6.664 | 8.989 | 428.7 |
| `go-single` (témoin, non classé) | 6.939 | 6.876 – 6.974 | 6.876 | 6.974 | 13.561 | 63.0 |
| `c-single` (témoin, non classé) | 9.194 | 9.178 – 9.207 | 9.178 | 9.207 | 9.165 | 66.3 |
| `zig-single` (témoin, non classé) | 9.619 | 9.609 – 9.637 | 9.609 | 9.637 | 9.589 | 66.3 |
| `rust-single` (témoin, non classé) | 12.785 | 12.768 – 12.826 | 12.768 | 12.826 | 12.736 | 66.0 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.000 | 0.998 – 1.003 | copie justifiée : copy of rust (multi); dynamic blocks 0.99 x the multi, no standard arena (JOURNAL.md, opt table) |
| `c-opt` | `c` | 0.103 | 0.102 – 0.104 | conforme |
| `csharp-opt` | `csharp-single` | 1.001 | 0.990 – 1.014 | copie justifiée : copy of csharp-single; the default GC stops every thread, multi 1.06 and opt 1.05 x the single (JOURNAL.md, opt table) |
| `go-opt` | `go` | 0.999 | 0.997 – 1.002 | copie justifiée : copy of go (multi); dynamic blocks 0.98 x, sync.Pool +64 % (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.947 | 0.836 – 1.111 | copie justifiée : copy of java (multi); atomic counter of blocks 1.05 and 1.07 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 0.823 | 0.816 – 0.832 | conforme |
| `tenor-opt` | `tenor` | 0.199 | 0.182 – 0.201 | conforme |
| `zig-opt` | `zig` | 0.129 | 0.128 – 0.130 | conforme |
