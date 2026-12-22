6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 8593456227342141881).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `zig-opt` | 2.878 | 2.872 – 2.879 | 2.872 | 2.879 | 3.201 | 303.6 |
| `nim-opt` | 3.993 | 3.982 – 4.005 | 3.982 | 4.005 | 4.234 | 159.3 |
| `nim-single` (témoin, non classé) | 4.223 | 4.207 – 4.245 | 4.207 | 4.245 | 4.208 | 159.0 |
| `java-opt` | 4.895 | 4.679 – 5.114 | 4.679 | 5.114 | 7.794 | 1262.5 |
| `go-opt` | 4.913 | 4.882 – 4.958 | 4.882 | 4.958 | 6.479 | 202.5 |
| `go-single` (témoin, non classé) | 4.932 | 4.899 – 4.982 | 4.899 | 4.982 | 6.497 | 199.3 |
| `java-single` (témoin, non classé) | 4.939 | 4.699 – 5.182 | 4.699 | 5.182 | 8.046 | 1259.8 |
| `tenor-single` (témoin, non classé) | 5.281 | 5.276 – 5.294 | 5.276 | 5.294 | 5.261 | 157.8 |
| `tenor-opt` | 5.292 | 5.283 – 5.313 | 5.283 | 5.313 | 5.271 | 157.9 |
| `rust-opt` | 5.842 | 5.667 – 5.920 | 5.667 | 5.920 | 6.129 | 199.3 |
| `rust-single` (témoin, non classé) | 6.283 | 6.257 – 6.321 | 6.257 | 6.321 | 6.260 | 198.8 |
| `c-opt` | 6.370 | 6.289 – 6.491 | 6.289 | 6.491 | 6.655 | 186.9 |
| `zig-single` (témoin, non classé) | 6.415 | 6.375 – 6.423 | 6.375 | 6.423 | 6.391 | 234.6 |
| `c-single` (témoin, non classé) | 6.718 | 6.658 – 6.758 | 6.658 | 6.758 | 6.693 | 186.4 |
| `csharp-opt` | 11.955 | 11.836 – 12.090 | 11.836 | 12.090 | 13.543 | 960.2 |
| `csharp-single` (témoin, non classé) | 11.989 | 11.828 – 12.126 | 11.828 | 12.126 | 13.625 | 980.2 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 0.930 | 0.901 – 0.939 | conforme |
| `c-opt` | `c-single` | 0.948 | 0.938 – 0.962 | conforme |
| `csharp-opt` | `csharp-single` | 0.997 | 0.985 – 1.016 | copie justifiée : copy of csharp-single; parallel walk 1.00 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 0.996 | 0.986 – 1.005 | copie justifiée : copy of go-single; parallel walk 0.99 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 0.991 | 0.964 – 1.059 | copie justifiée : copy of java-single; parallel walk 0.99 x the single, the sequential parse dominates (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.945 | 0.941 – 0.949 | conforme |
| `tenor-opt` | `tenor-single` | 1.002 | 0.999 – 1.005 | copie justifiée : copy of tenor-single; a parallel walk and regions were measured slower (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 0.449 | 0.448 – 0.450 | conforme |
