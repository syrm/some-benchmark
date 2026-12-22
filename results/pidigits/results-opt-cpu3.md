6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 16483993486216285960).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `c-single` (témoin, non classé) | 4.009 | 4.007 – 4.024 | 4.007 | 4.024 | 3.995 | 2.8 |
| `c-opt` | 4.011 | 4.006 – 4.024 | 4.006 | 4.024 | 3.996 | 2.8 |
| `rust-single` (témoin, non classé) | 4.192 | 4.190 – 4.205 | 4.190 | 4.205 | 4.177 | 2.7 |
| `rust-opt` | 4.194 | 4.189 – 4.195 | 4.189 | 4.195 | 4.179 | 2.6 |
| `java-single` (témoin, non classé) | 5.244 | 5.204 – 5.337 | 5.204 | 5.337 | 5.650 | 232.1 |
| `java-opt` | 5.246 | 5.216 – 5.257 | 5.216 | 5.257 | 5.678 | 232.1 |
| `go-opt` | 5.873 | 5.869 – 5.879 | 5.869 | 5.879 | 6.094 | 7.7 |
| `go-single` (témoin, non classé) | 5.876 | 5.861 – 5.881 | 5.861 | 5.881 | 6.099 | 7.7 |
| `zig-opt` | 5.939 | 5.936 – 5.943 | 5.936 | 5.943 | 5.918 | 3.0 |
| `zig-single` (témoin, non classé) | 5.941 | 5.938 – 5.956 | 5.938 | 5.956 | 5.920 | 3.0 |
| `tenor-opt` | 6.882 | 6.880 – 6.885 | 6.880 | 6.885 | 6.857 | 3.1 |
| `tenor-single` (témoin, non classé) | 6.887 | 6.879 – 6.896 | 6.879 | 6.896 | 6.863 | 3.2 |
| `csharp-single` (témoin, non classé) | 7.035 | 6.961 – 7.225 | 6.961 | 7.225 | 7.078 | 46.9 |
| `csharp-opt` | 7.052 | 7.034 – 7.164 | 7.034 | 7.164 | 7.095 | 46.8 |
| `nim-opt` | 7.655 | 7.651 – 7.660 | 7.651 | 7.660 | 7.628 | 4.6 |
| `nim-single` (témoin, non classé) | 7.660 | 7.651 – 7.663 | 7.651 | 7.663 | 7.633 | 4.6 |

Contrôle « Jamais plus lent » (SPEC §5.4) : chaque programme opt contre le plus rapide des programmes single et multi de son langage, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust-single` | 1.000 | 0.998 – 1.001 | copie justifiée : copy of rust-single; sequential spigot (JOURNAL.md, opt table) |
| `c-opt` | `c-single` | 1.000 | 1.000 – 1.002 | copie justifiée : copy of c-single; sequential spigot (JOURNAL.md, opt table) |
| `csharp-opt` | `csharp-single` | 1.003 | 0.994 – 1.010 | copie justifiée : copy of csharp-single; sequential spigot (JOURNAL.md, opt table) |
| `go-opt` | `go-single` | 1.000 | 0.999 – 1.001 | copie justifiée : copy of go-single; sequential spigot (JOURNAL.md, opt table) |
| `java-opt` | `java-single` | 1.000 | 0.990 – 1.009 | copie justifiée : copy of java-single; sequential spigot (JOURNAL.md, opt table) |
| `nim-opt` | `nim-single` | 0.999 | 0.999 – 1.000 | copie justifiée : copy of nim-single; sequential spigot (JOURNAL.md, opt table) |
| `tenor-opt` | `tenor-single` | 0.999 | 0.998 – 1.000 | copie justifiée : copy of tenor-single; sequential spigot (JOURNAL.md, opt table) |
| `zig-opt` | `zig-single` | 1.000 | 0.999 – 1.000 | copie justifiée : copy of zig-single; sequential spigot (JOURNAL.md, opt table) |
