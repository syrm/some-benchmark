5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 3909558592001400768).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `nim-opt` | 1.822 | – | 1.805 | 1.824 | 4.516 | 297.2 |
| `rust-opt` | 2.493 | – | 2.392 | 2.558 | 6.527 | 236.7 |
| `go-opt` | 3.033 | – | 2.986 | 3.163 | 8.010 | 306.0 |
| `java-opt` | 3.531 | – | 3.341 | 3.878 | 8.920 | 1660.6 |
| `c-opt` | 3.706 | – | 3.694 | 3.718 | 10.060 | 190.0 |
| `nim-single` (témoin, non classé) | 4.085 | – | 4.080 | 4.093 | 4.071 | 215.3 |
| `java-single` (témoin, non classé) | 4.512 | – | 4.401 | 4.825 | 6.999 | 1282.4 |
| `zig-opt` | 4.739 | – | 4.452 | 4.790 | 11.917 | 261.2 |
| `rust-single` (témoin, non classé) | 4.809 | – | 4.805 | 4.819 | 4.791 | 174.9 |
| `go-single` (témoin, non classé) | 4.896 | – | 4.838 | 5.007 | 8.101 | 255.2 |
| `tenor-opt` | 4.950 | – | 4.945 | 4.955 | 4.932 | 182.6 |
| `zig-single` (témoin, non classé) | 5.555 | – | 5.541 | 5.565 | 5.535 | 261.9 |
| `tenor-single` (témoin, non classé) | 6.419 | – | 6.410 | 6.435 | 6.395 | 217.4 |
| `c-single` (témoin, non classé) | 7.345 | – | 7.331 | 7.365 | 7.319 | 162.7 |
| `csharp-opt` | 8.282 | – | 8.230 | 8.445 | 12.878 | 1217.0 |
| `csharp-single` (témoin, non classé) | 9.880 | – | 9.764 | 10.056 | 11.271 | 744.6 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.518 | 0.498 – 0.531 | conforme |
| `c-opt` | `c-single` | 0.505 | 0.502 – 0.506 | conforme |
| `csharp-opt` | `csharp-single` | 0.838 | 0.820 – 0.864 | conforme |
| `go-opt` | `go-single` | 0.620 | 0.605 – 0.632 | conforme |
| `java-opt` | `java-single` | 0.783 | 0.698 – 0.881 | conforme |
| `nim-opt` | `nim-single` | 0.446 | 0.441 – 0.447 | conforme |
| `tenor-opt` | `tenor-single` | 0.771 | 0.770 – 0.773 | conforme |
| `zig-opt` | `zig-single` | 0.853 | 0.801 – 0.861 | conforme |
