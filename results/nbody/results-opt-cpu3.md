6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 12887820222195715889).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-single` (témoin, non classé) | 0.794 | 0.794 – 0.794 | 0.794 | 0.794 | 0.791 | 2.3 |
| `zig-opt` | 0.794 | 0.794 – 0.797 | 0.794 | 0.797 | 0.792 | 2.3 |
| `c-opt` | 0.941 | 0.941 – 0.946 | 0.941 | 0.946 | 0.938 | 2.3 |
| `c-single` (témoin, non classé) | 0.943 | 0.941 – 0.957 | 0.941 | 0.957 | 0.940 | 2.2 |
| `rust-single` (témoin, non classé) | 0.966 | 0.965 – 0.968 | 0.965 | 0.968 | 0.963 | 2.1 |
| `rust-opt` | 0.967 | 0.965 – 1.003 | 0.965 | 1.003 | 0.964 | 2.1 |
| `nim-opt` | 1.251 | 1.248 – 1.282 | 1.248 | 1.282 | 1.248 | 2.3 |
| `tenor-opt` | 1.321 | 1.321 – 1.321 | 1.321 | 1.321 | 1.317 | 2.8 |
| `tenor-single` (témoin, non classé) | 1.399 | 1.399 – 1.399 | 1.399 | 1.399 | 1.395 | 2.8 |
| `go-opt` | 1.697 | 1.697 – 1.697 | 1.697 | 1.697 | 1.696 | 2.1 |
| `go-single` (témoin, non classé) | 1.697 | 1.696 – 1.736 | 1.696 | 1.736 | 1.696 | 2.1 |
| `java-opt` | 1.703 | 1.689 – 1.725 | 1.689 | 1.725 | 1.825 | 44.6 |
| `nim-single` (témoin, non classé) | 1.737 | 1.737 – 1.899 | 1.737 | 1.899 | 1.733 | 2.3 |
| `csharp-opt` | 1.909 | 1.909 – 1.914 | 1.909 | 1.914 | 1.908 | 32.5 |
| `csharp-single` (témoin, non classé) | 1.911 | 1.910 – 1.915 | 1.910 | 1.915 | 1.908 | 32.5 |
| `java-single` (témoin, non classé) | 1.964 | 1.957 – 1.975 | 1.957 | 1.975 | 2.107 | 45.2 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 1.004 | 0.969 – 1.045 | copie justifiée : copy of rust-single; disjoint slices (family 5) 0.99 x the single, interval up to 1.03, bench of v1.10 (JOURNAL.md, nbody) |
| `c-opt` | `c-single` | 1.024 | 0.963 – 1.051 | copie justifiée : copy of c-single; restrict pointers (family 5) 0.99 x the single, interval up to 1.01, bench of v1.10 (JOURNAL.md, nbody) |
| `csharp-opt` | `csharp-single` | 0.998 | 0.993 – 1.004 | copie justifiée : copy of csharp-single; struct Body 0.99 x the single, structure of arrays in the noise (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 1.000 | 0.970 – 1.000 | copie justifiée : copy of go-single; no family gains 3 % (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.856 | 0.845 – 0.866 | conforme |
| `nim-opt` | `nim-single` | 0.706 | 0.656 – 0.763 | conforme |
| `tenor-opt` | `tenor-single` | 0.968 | 0.944 – 0.974 | conforme |
| `zig-opt` | `zig-single` | 1.004 | 0.976 – 1.028 | copie justifiée : copy of zig-single; noalias pointers (family 5) 1.04 x the single, bench of v1.10 (JOURNAL.md, nbody) |
