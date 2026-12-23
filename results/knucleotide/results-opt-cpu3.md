6 manches en 3 passages sur 3 (2 manches et 1 d'échauffement par passage), ordre tiré au hasard à chaque manche (graine 9973593522083279350).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-opt` | 0.803 | 0.797 – 0.805 | 0.797 | 0.805 | 2.178 | 42.2 |
| `rust-opt` | 0.824 | 0.822 – 0.826 | 0.822 | 0.826 | 2.211 | 42.2 |
| `c` (témoin, non classé) | 0.899 | 0.897 – 0.902 | 0.897 | 0.902 | 2.451 | 42.3 |
| `rust` (témoin, non classé) | 0.917 | 0.917 – 0.919 | 0.917 | 0.919 | 2.478 | 42.3 |
| `zig-opt` | 1.068 | 1.063 – 1.072 | 1.063 | 1.072 | 2.653 | 58.1 |
| `go-opt` | 1.229 | 1.226 – 1.245 | 1.226 | 1.245 | 2.972 | 96.4 |
| `go` (témoin, non classé) | 1.235 | 1.230 – 1.245 | 1.230 | 1.245 | 2.980 | 100.1 |
| `csharp` (témoin, non classé) | 1.371 | 1.367 – 1.393 | 1.367 | 1.393 | 3.018 | 173.8 |
| `csharp-opt` | 1.373 | 1.366 – 1.418 | 1.366 | 1.418 | 3.022 | 173.8 |
| `java-opt` | 1.446 | 1.391 – 1.470 | 1.391 | 1.470 | 3.405 | 145.8 |
| `zig` (témoin, non classé) | 1.448 | 1.444 – 1.453 | 1.444 | 1.453 | 3.686 | 55.8 |
| `c-single` (témoin, non classé) | 1.548 | 1.536 – 1.557 | 1.536 | 1.557 | 1.542 | 38.1 |
| `nim-opt` | 1.569 | 1.563 – 1.576 | 1.563 | 1.576 | 3.475 | 102.8 |
| `nim` (témoin, non classé) | 1.598 | 1.596 – 1.600 | 1.596 | 1.600 | 3.931 | 114.3 |
| `rust-single` (témoin, non classé) | 1.663 | 1.656 – 1.678 | 1.656 | 1.678 | 1.657 | 38.3 |
| `java` (témoin, non classé) | 1.700 | 1.638 – 1.883 | 1.638 | 1.883 | 3.967 | 183.2 |
| `tenor` (témoin, non classé) | 1.881 | 1.861 – 1.893 | 1.861 | 1.893 | 5.139 | 51.4 |
| `tenor-opt` | 1.886 | 1.857 – 1.956 | 1.857 | 1.956 | 5.156 | 50.9 |
| `go-single` (témoin, non classé) | 2.087 | 2.078 – 2.099 | 2.078 | 2.099 | 2.159 | 91.2 |
| `csharp-single` (témoin, non classé) | 2.129 | 2.122 – 2.141 | 2.122 | 2.141 | 2.136 | 124.7 |
| `java-single` (témoin, non classé) | 2.194 | 2.181 – 2.218 | 2.181 | 2.218 | 2.478 | 148.1 |
| `tenor-single` (témoin, non classé) | 2.229 | 2.215 – 2.247 | 2.215 | 2.247 | 2.222 | 50.5 |
| `zig-single` (témoin, non classé) | 2.428 | 2.406 – 2.445 | 2.406 | 2.445 | 2.420 | 50.8 |
| `nim-single` (témoin, non classé) | 2.815 | 2.780 – 2.844 | 2.780 | 2.844 | 2.806 | 79.0 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.896 | 0.894 – 0.898 | conforme |
| `c-opt` | `c` | 0.891 | 0.889 – 0.944 | conforme |
| `csharp-opt` | `csharp` | 1.002 | 0.987 – 1.016 | copie justifiée : copy of csharp (multi); blocks taken one by one 1.00 x the multi, AggressiveInlining -0.4 % (JOURNAL.md, opt table) |
| `go-opt` | `go` | 0.962 | 0.935 – 1.005 | copie justifiée : copy of go (multi); blocks taken one by one 0.99 x the multi (JOURNAL.md, opt table) |
| `java-opt` | `java` | 0.689 | 0.595 – 0.747 | conforme |
| `nim-opt` | `nim` | 0.881 | 0.861 – 0.893 | conforme |
| `tenor-opt` | `tenor` | 0.995 | 0.984 – 1.030 | copie justifiée : copy of tenor (multi); blocks taken one by one 1.00 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.769 | 0.728 – 0.773 | conforme |
