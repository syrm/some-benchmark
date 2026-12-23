6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 1738264874882791191).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-opt` | 0.795 | 0.795 – 0.801 | 0.795 | 0.801 | 0.792 | 2.3 |
| `zig-single` (témoin, non classé) | 0.795 | 0.795 – 0.798 | 0.795 | 0.798 | 0.792 | 2.3 |
| `c-single` (témoin, non classé) | 0.961 | 0.950 – 0.982 | 0.950 | 0.982 | 0.958 | 2.3 |
| `c-opt` | 0.967 | 0.944 – 0.977 | 0.944 | 0.977 | 0.963 | 2.2 |
| `rust-single` (témoin, non classé) | 0.971 | 0.970 – 0.987 | 0.970 | 0.987 | 0.967 | 2.1 |
| `rust-opt` | 0.978 | 0.971 – 0.998 | 0.971 | 0.998 | 0.974 | 2.2 |
| `nim-opt` | 1.289 | 1.265 – 1.311 | 1.265 | 1.311 | 1.285 | 2.3 |
| `tenor-opt` | 1.362 | 1.352 – 1.366 | 1.352 | 1.366 | 1.357 | 2.8 |
| `tenor-single` (témoin, non classé) | 1.448 | 1.431 – 1.453 | 1.431 | 1.453 | 1.443 | 2.8 |
| `go-single` (témoin, non classé) | 1.736 | 1.730 – 1.739 | 1.730 | 1.739 | 1.735 | 2.1 |
| `go-opt` | 1.737 | 1.734 – 1.738 | 1.734 | 1.738 | 1.736 | 2.1 |
| `java-opt` | 1.760 | 1.739 – 1.767 | 1.739 | 1.767 | 1.895 | 44.7 |
| `nim-single` (témoin, non classé) | 1.772 | 1.764 – 1.796 | 1.764 | 1.796 | 1.767 | 2.3 |
| `csharp-single` (témoin, non classé) | 1.966 | 1.963 – 1.969 | 1.963 | 1.969 | 1.961 | 32.5 |
| `csharp-opt` | 1.966 | 1.952 – 1.970 | 1.952 | 1.970 | 1.962 | 32.5 |
| `java-single` (témoin, non classé) | 2.001 | 1.991 – 2.024 | 1.991 | 2.024 | 2.141 | 45.2 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 1.006 | 0.995 – 1.032 | copie justifiée : copy of rust-single; disjoint slices (family 5) 0.99 x the single, interval up to 1.03, bench of v1.10 (JOURNAL.md, nbody) |
| `c-opt` | `c-single` | 0.989 | 0.954 – 1.045 | copie justifiée : copy of c-single; restrict pointers (family 5) 0.99 x the single, interval up to 1.01, bench of v1.10 (JOURNAL.md, nbody) |
| `csharp-opt` | `csharp-single` | 1.000 | 0.996 – 1.004 | copie justifiée : copy of csharp-single; struct Body 0.99 x the single, structure of arrays in the noise (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 1.001 | 0.999 – 1.002 | copie justifiée : copy of go-single; no family gains 3 % (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.871 | 0.860 – 0.876 | conforme |
| `nim-opt` | `nim-single` | 0.731 | 0.716 – 0.749 | conforme |
| `tenor-opt` | `tenor-single` | 0.926 | 0.895 – 0.937 | conforme |
| `zig-opt` | `zig-single` | 1.001 | 0.997 – 1.009 | copie justifiée : copy of zig-single; noalias pointers (family 5) 1.04 x the single, bench of v1.10 (JOURNAL.md, nbody) |
