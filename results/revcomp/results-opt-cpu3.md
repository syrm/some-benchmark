6 manches (+1 d'échauffement), ordre tiré au hasard à chaque manche (graine 14974468335950460366).

| Programme | Temps réel, médiane (s) | IC 95 % (s) | Min (s) | Max (s) | Temps CPU, médiane (s) | Mémoire, médiane (Mio) |
|:---|---:|---:|---:|---:|---:|---:|
| `rust-opt` | 0.592 | 0.586 – 0.601 | 0.586 | 0.601 | 0.939 | 365.8 |
| `c-opt` | 0.594 | 0.589 – 0.600 | 0.589 | 0.600 | 0.911 | 365.7 |
| `c` (témoin, non classé) | 0.615 | 0.611 – 0.645 | 0.611 | 0.645 | 0.901 | 365.8 |
| `rust` (témoin, non classé) | 0.747 | 0.744 – 0.757 | 0.744 | 0.757 | 1.128 | 365.8 |
| `zig-opt` | 0.840 | 0.833 – 0.844 | 0.833 | 0.844 | 1.073 | 366.9 |
| `c-single` (témoin, non classé) | 0.911 | 0.901 – 0.930 | 0.901 | 0.930 | 0.903 | 365.5 |
| `zig` (témoin, non classé) | 1.077 | 1.070 – 1.088 | 1.070 | 1.088 | 1.762 | 366.9 |
| `csharp` (témoin, non classé) | 1.254 | 1.249 – 1.266 | 1.249 | 1.266 | 1.814 | 759.9 |
| `rust-single` (témoin, non classé) | 1.335 | 1.324 – 1.340 | 1.324 | 1.340 | 1.323 | 365.6 |
| `csharp-opt` | 1.355 | 1.349 – 1.371 | 1.349 | 1.371 | 2.104 | 760.2 |
| `tenor` (témoin, non classé) | 1.501 | 1.496 – 1.521 | 1.496 | 1.521 | 2.487 | 500.9 |
| `go-opt` | 1.508 | 1.441 – 1.528 | 1.441 | 1.528 | 2.565 | 804.8 |
| `tenor-opt` | 1.510 | 1.499 – 1.521 | 1.499 | 1.521 | 2.494 | 500.9 |
| `go` (témoin, non classé) | 1.515 | 1.477 – 1.571 | 1.477 | 1.571 | 2.594 | 683.5 |
| `nim` (témoin, non classé) | 1.662 | 1.644 – 1.674 | 1.644 | 1.674 | 2.056 | 852.6 |
| `nim-opt` | 1.709 | 1.699 – 1.727 | 1.699 | 1.727 | 2.216 | 852.6 |
| `zig-single` (témoin, non classé) | 1.743 | 1.738 – 1.766 | 1.738 | 1.766 | 1.729 | 365.8 |
| `csharp-single` (témoin, non classé) | 1.766 | 1.668 – 1.771 | 1.668 | 1.771 | 1.788 | 759.2 |
| `java-opt` | 1.784 | 1.721 – 1.794 | 1.721 | 1.794 | 2.563 | 957.5 |
| `java` (témoin, non classé) | 1.990 | 1.961 – 1.996 | 1.961 | 1.996 | 2.658 | 957.6 |
| `tenor-single` (témoin, non classé) | 2.002 | 1.995 – 2.019 | 1.995 | 2.019 | 1.984 | 500.8 |
| `go-single` (témoin, non classé) | 2.035 | 2.010 – 2.057 | 2.010 | 2.057 | 2.704 | 804.7 |
| `nim-single` (témoin, non classé) | 2.061 | 2.051 – 2.065 | 2.051 | 2.065 | 2.046 | 852.0 |
| `java-single` (témoin, non classé) | 2.113 | 2.108 – 2.122 | 2.108 | 2.122 | 2.404 | 975.6 |

Contrôle « Jamais moins bien en mémoire × temps » (SPEC §5.4) : chaque programme opt contre le meilleur des programmes single et multi de son langage en mémoire × temps, mesurés dans les mêmes manches.

| Programme | Témoin | Rapport mémoire × temps | IC 95 % | Verdict |
|:---|:---|---:|---:|:---|
| `rust-opt` | `rust` | 0.793 | 0.781 – 0.795 | conforme |
| `c-opt` | `c` | 0.966 | 0.938 – 0.977 | conforme |
| `csharp-opt` | `csharp` | 1.080 | 1.074 – 1.088 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `go-opt` | `go` | 1.158 | 0.814 – 1.463 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `java-opt` | `java` | 0.898 | 0.841 – 0.939 | conforme |
| `nim-opt` | `nim` | 1.028 | 1.019 – 1.038 | non conforme : moins de 3 % de gain ou IC qui atteint 1 |
| `tenor-opt` | `tenor` | 1.006 | 0.999 – 1.009 | copie justifiée : copy of tenor (multi); overlapping fill and compaction took 1.03 x the multi (JOURNAL.md, opt table) |
| `zig-opt` | `zig` | 0.780 | 0.776 – 0.785 | conforme |
