6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 153143506198706181).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-single` (témoin, non classé) | 0.793 | 0.793 – 0.794 | 0.793 | 0.794 | 0.791 | 2.3 |
| `zig-opt` | 0.793 | 0.793 – 0.793 | 0.793 | 0.793 | 0.791 | 2.3 |
| `c-opt` | 0.940 | 0.940 – 0.941 | 0.940 | 0.941 | 0.938 | 2.3 |
| `c-single` (témoin, non classé) | 0.940 | 0.940 – 0.986 | 0.940 | 0.986 | 0.938 | 2.2 |
| `rust-single` (témoin, non classé) | 0.964 | 0.964 – 0.970 | 0.964 | 0.970 | 0.962 | 2.1 |
| `rust-opt` | 0.964 | 0.964 – 0.981 | 0.964 | 0.981 | 0.962 | 2.2 |
| `nim-opt` | 1.263 | 1.248 – 1.281 | 1.248 | 1.281 | 1.260 | 2.3 |
| `tenor-opt` | 1.320 | 1.320 – 1.321 | 1.320 | 1.321 | 1.317 | 2.8 |
| `tenor-single` (témoin, non classé) | 1.399 | 1.397 – 1.399 | 1.397 | 1.399 | 1.395 | 2.9 |
| `go-single` (témoin, non classé) | 1.696 | 1.696 – 1.696 | 1.696 | 1.696 | 1.696 | 2.1 |
| `go-opt` | 1.696 | 1.696 – 1.697 | 1.696 | 1.697 | 1.696 | 2.1 |
| `java-opt` | 1.707 | 1.698 – 1.725 | 1.698 | 1.725 | 1.831 | 44.8 |
| `nim-single` (témoin, non classé) | 1.737 | 1.737 – 1.737 | 1.737 | 1.737 | 1.733 | 2.3 |
| `csharp-single` (témoin, non classé) | 1.909 | 1.909 – 1.910 | 1.909 | 1.910 | 1.908 | 32.5 |
| `csharp-opt` | 1.912 | 1.908 – 1.921 | 1.908 | 1.921 | 1.908 | 32.5 |
| `java-single` (témoin, non classé) | 1.973 | 1.967 – 1.979 | 1.967 | 1.979 | 2.114 | 45.3 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 1.036 | 1.000 – 1.064 | copie justifiée : copy of rust-single; disjoint slices (family 5) 0.99 x the single, interval up to 1.03, bench of v1.10 (JOURNAL.md, nbody) |
| `c-opt` | `c-single` | 1.012 | 0.923 – 1.048 | copie justifiée : copy of c-single; restrict pointers (family 5) 0.99 x the single, interval up to 1.01, bench of v1.10 (JOURNAL.md, nbody) |
| `csharp-opt` | `csharp-single` | 1.001 | 0.998 – 1.009 | copie justifiée : copy of csharp-single; struct Body 0.99 x the single, structure of arrays in the noise (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 1.000 | 0.993 – 1.000 | copie justifiée : copy of go-single; no family gains 3 % (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.857 | 0.849 – 0.869 | conforme |
| `nim-opt` | `nim-single` | 0.723 | 0.697 – 0.759 | conforme |
| `tenor-opt` | `tenor-single` | 0.936 | 0.898 – 0.991 | conforme |
| `zig-opt` | `zig-single` | 1.001 | 0.975 – 1.014 | copie justifiée : copy of zig-single; noalias pointers (family 5) 1.04 x the single, bench of v1.10 (JOURNAL.md, nbody) |
