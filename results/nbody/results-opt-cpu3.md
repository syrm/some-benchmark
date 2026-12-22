6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 12630512306706054603).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-single` (témoin, non classé) | 0.795 | 0.795 – 0.799 | 0.795 | 0.799 | 0.792 | 2.3 |
| `zig-opt` | 0.796 | 0.795 – 0.798 | 0.795 | 0.798 | 0.793 | 2.3 |
| `c-single` (témoin, non classé) | 0.967 | 0.953 – 0.993 | 0.953 | 0.993 | 0.963 | 2.3 |
| `rust-single` (témoin, non classé) | 0.971 | 0.967 – 0.988 | 0.967 | 0.988 | 0.967 | 2.1 |
| `rust-opt` | 0.972 | 0.970 – 0.985 | 0.970 | 0.985 | 0.969 | 2.1 |
| `c-opt` | 0.975 | 0.963 – 0.984 | 0.963 | 0.984 | 0.971 | 2.2 |
| `nim-opt` | 1.350 | 1.327 – 1.370 | 1.327 | 1.370 | 1.345 | 2.3 |
| `tenor-opt` | 1.363 | 1.348 – 1.367 | 1.348 | 1.367 | 1.358 | 2.8 |
| `tenor-single` (témoin, non classé) | 1.453 | 1.446 – 1.457 | 1.446 | 1.457 | 1.449 | 2.8 |
| `go-opt` | 1.730 | 1.716 – 1.744 | 1.716 | 1.744 | 1.729 | 2.1 |
| `go-single` (témoin, non classé) | 1.734 | 1.724 – 1.736 | 1.724 | 1.736 | 1.733 | 2.1 |
| `java-opt` | 1.757 | 1.723 – 1.770 | 1.723 | 1.770 | 1.881 | 44.6 |
| `nim-single` (témoin, non classé) | 1.771 | 1.759 – 1.791 | 1.759 | 1.791 | 1.765 | 2.3 |
| `csharp-opt` | 1.959 | 1.956 – 1.971 | 1.956 | 1.971 | 1.957 | 32.5 |
| `csharp-single` (témoin, non classé) | 1.967 | 1.945 – 1.982 | 1.945 | 1.982 | 1.962 | 32.5 |
| `java-single` (témoin, non classé) | 1.993 | 1.978 – 2.002 | 1.978 | 2.002 | 2.133 | 45.3 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 1.001 | 0.990 – 1.013 | copie justifiée : copy of rust-single; no family gains 3 % (JOURNAL.md, opt table) |
| `c-opt` | `c-single` | 1.008 | 0.978 – 1.022 | copie justifiée : copy of c-single; no family gains 3 % (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp-single` | 0.996 | 0.990 – 1.003 | copie justifiée : copy of csharp-single; struct Body 0.99 x the single, structure of arrays in the noise (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 0.998 | 0.990 – 1.005 | copie justifiée : copy of go-single; no family gains 3 % (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.882 | 0.871 – 0.886 | conforme |
| `nim-opt` | `nim-single` | 0.762 | 0.757 – 0.774 | conforme |
| `tenor-opt` | `tenor-single` | 0.938 | 0.929 – 0.942 | conforme |
| `zig-opt` | `zig-single` | 1.001 | 0.999 – 1.002 | copie justifiée : copy of zig-single; no family gains 3 % (JOURNAL.md, opt table) |
