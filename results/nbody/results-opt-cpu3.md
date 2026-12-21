5 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 6149354158263645192).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-single` (témoin, non classé) | 0.795 | – | 0.795 | 0.796 | 0.792 | 2.4 |
| `zig-opt` | 0.796 | – | 0.795 | 0.798 | 0.793 | 2.3 |
| `c-opt` | 0.958 | – | 0.952 | 0.968 | 0.954 | 2.3 |
| `c-single` (témoin, non classé) | 0.962 | – | 0.949 | 0.973 | 0.959 | 2.3 |
| `rust-single` (témoin, non classé) | 0.970 | – | 0.969 | 0.971 | 0.967 | 2.1 |
| `rust-opt` | 0.971 | – | 0.970 | 0.984 | 0.967 | 2.1 |
| `nim-opt` | 1.349 | – | 1.343 | 1.376 | 1.345 | 2.3 |
| `tenor-opt` | 1.358 | – | 1.336 | 1.367 | 1.354 | 2.8 |
| `tenor-single` (témoin, non classé) | 1.445 | – | 1.411 | 1.449 | 1.441 | 2.8 |
| `go-opt` | 1.733 | – | 1.723 | 1.736 | 1.732 | 2.1 |
| `go-single` (témoin, non classé) | 1.737 | – | 1.718 | 1.738 | 1.735 | 2.1 |
| `java-opt` | 1.750 | – | 1.735 | 1.778 | 1.875 | 44.7 |
| `nim-single` (témoin, non classé) | 1.770 | – | 1.759 | 1.772 | 1.765 | 2.3 |
| `csharp-opt` | 1.966 | – | 1.961 | 1.988 | 1.960 | 32.5 |
| `csharp-single` (témoin, non classé) | 1.966 | – | 1.959 | 1.968 | 1.963 | 32.5 |
| `java-single` (témoin, non classé) | 1.996 | – | 1.983 | 2.005 | 2.135 | 45.1 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 1.000 | 0.999 – 1.016 | copie justifiée : copy of rust-single; no family gains 3 % (JOURNAL.md, opt table) |
| `c-opt` | `c-single` | 0.995 | 0.983 – 1.021 | copie justifiée : copy of c-single; no family gains 3 % (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp-single` | 1.000 | 0.996 – 1.012 | copie justifiée : copy of csharp-single; struct Body 0.99 x the single, structure of arrays in the noise (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 0.998 | 0.992 – 1.006 | copie justifiée : copy of go-single; no family gains 3 % (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.877 | 0.869 – 0.894 | conforme |
| `nim-opt` | `nim-single` | 0.762 | 0.758 – 0.782 | conforme |
| `tenor-opt` | `tenor-single` | 0.940 | 0.939 – 0.948 | conforme |
| `zig-opt` | `zig-single` | 1.001 | 1.000 – 1.004 | copie justifiée : copy of zig-single; no family gains 3 % (JOURNAL.md, opt table) |
