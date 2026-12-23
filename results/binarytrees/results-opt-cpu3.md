6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 8540281210610395554).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.485 | 0.483 – 0.486 | 0.483 | 0.486 | 1.424 | 66.3 |
| `tenor-opt` | 0.535 | 0.513 – 0.566 | 0.513 | 0.566 | 1.572 | 66.6 |
| `zig-opt` | 0.614 | 0.611 – 0.616 | 0.611 | 0.616 | 1.797 | 114.9 |
| `java` (témoin, non classé) | 1.227 | 1.215 – 1.601 | 1.215 | 1.601 | 2.996 | 906.5 |
| `java-opt` | 1.231 | 1.211 – 1.528 | 1.211 | 1.528 | 2.983 | 894.1 |
| `nim-opt` | 1.842 | 1.840 – 1.847 | 1.840 | 1.847 | 5.409 | 132.5 |
| `nim` (témoin, non classé) | 2.199 | 2.197 – 2.205 | 2.197 | 2.205 | 5.956 | 148.8 |
| `java-single` (témoin, non classé) | 2.251 | 2.229 – 2.910 | 2.229 | 2.910 | 2.741 | 855.8 |
| `tenor` (témoin, non classé) | 2.698 | 2.688 – 2.729 | 2.688 | 2.729 | 7.743 | 42.8 |
| `tenor-single` (témoin, non classé) | 3.014 | 2.995 – 3.441 | 2.995 | 3.441 | 3.006 | 34.7 |
| `go-opt` | 4.474 | 4.448 – 4.495 | 4.448 | 4.495 | 12.978 | 101.8 |
| `go` (témoin, non classé) | 4.488 | 4.450 – 4.534 | 4.450 | 4.534 | 13.006 | 105.2 |
| `c` (témoin, non classé) | 4.668 | 4.666 – 4.672 | 4.666 | 4.672 | 13.259 | 114.0 |
| `zig` (témoin, non classé) | 4.822 | 4.818 – 4.824 | 4.818 | 4.824 | 13.694 | 115.1 |
| `nim-single` (témoin, non classé) | 5.699 | 5.685 – 5.724 | 5.685 | 5.724 | 5.684 | 116.0 |
| `rust` (témoin, non classé) | 5.876 | 5.866 – 5.889 | 5.866 | 5.889 | 16.620 | 82.0 |
| `rust-opt` | 5.883 | 5.873 – 5.886 | 5.873 | 5.886 | 16.640 | 82.0 |
| `csharp-single` (témoin, non classé) | 6.144 | 6.063 – 6.297 | 6.063 | 6.297 | 6.444 | 212.2 |
| `csharp-opt` | 6.352 | 6.299 – 6.455 | 6.299 | 6.455 | 6.657 | 211.3 |
| `csharp` (témoin, non classé) | 6.745 | 6.601 – 6.987 | 6.601 | 6.987 | 9.193 | 455.9 |
| `go-single` (témoin, non classé) | 6.884 | 6.845 – 6.906 | 6.845 | 6.906 | 13.527 | 62.1 |
| `c-single` (témoin, non classé) | 9.209 | 9.179 – 9.223 | 9.179 | 9.223 | 9.185 | 66.2 |
| `zig-single` (témoin, non classé) | 9.631 | 9.623 – 9.643 | 9.623 | 9.643 | 9.606 | 66.2 |
| `rust-single` (témoin, non classé) | 12.805 | 12.757 – 12.914 | 12.757 | 12.914 | 12.761 | 66.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 1.000 | 0.999 – 1.003 | copie justifiée : copy of rust (multi); dynamic blocks 0.99 x the multi, no standard arena (JOURNAL.md, opt table) |
| `c-opt` | `c` | 0.061 | 0.060 – 0.061 | conforme |
| `csharp-opt` | `csharp-single` | 1.026 | 1.005 – 1.038 | copie justifiée : copy of csharp-single; the default GC stops every thread, multi 1.06 and opt 1.05 x the single (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 1.062 | 0.925 – 1.173 | copie justifiée : copy of go (multi); dynamic blocks 0.98 x, sync.Pool +64 % (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.987 | 0.404 – 2.216 | copie justifiée : copy of java (multi); atomic counter of blocks 1.05 and 1.07 x the multi (JOURNAL.md, opt table) |
| `nim-opt` | `nim` | 0.746 | 0.744 – 0.748 | conforme |
| `tenor-opt` | `tenor-single` | 0.340 | 0.307 – 0.357 | conforme |
| `zig-opt` | `zig` | 0.127 | 0.127 – 0.128 | conforme |
