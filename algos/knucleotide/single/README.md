# knucleotide : algorithme du tableau single

Tous les programmes du tableau single de knucleotide suivent **exactement** l'algorithme naïf
ci-dessous. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c-single`).

## Algorithme

```
code(A) = 0, code(C) = 1, code(G) = 2, code(T) = 3

compter(seq, k, first, last, table) :           -- positions first … last-1
    pour i de first à last-1 :
        clé = 0 ; pour j de 0 à k-1 : clé = clé * 4 + code(seq[i+j])     -- entier 64 bits
        table[clé] = table[clé] + 1                                        -- 0 si absente

table_de(seq, k) : table vide ; compter(seq, k, 0, len - k + 1, table)

fréquences(k) :
    table = table_de(seq, k) ; total = len - k + 1
    entrées triées par compte décroissant, puis par clé croissante (= ordre alphabétique)
    pour chacune : "{k-mer} {100 * compte / total, en flottant 64 bits, %.3f}\n"
    puis "\n"

main :
    lire toute l'entrée standard ; seq = les lignes qui suivent la ligne commençant par ">THREE",
    jusqu'à la ligne suivante commençant par '>' ou la fin, sans '\n', en majuscules
    fréquences(1) ; fréquences(2)
    pour m dans GGT, GGTA, GGTATT, GGTATTTTAATT, GGTATTTTAATTTATAGT :
        table = table_de(seq, longueur de m) ; afficher "{table[clé de m] ou 0}\t{m}\n"
```

Entrée : la sortie de fasta, sur l'entrée standard. Le tableau single utilise la taille de
`bench-sizes.txt` (fasta 1 000 000, une séquence THREE de 5 millions de nucléotides).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **La table de hachage standard du langage**, avec son hachage par défaut :
  `std::collections::HashMap` en Rust, `std.AutoHashMap` en Zig, `tenor.util.HashMap` en Tenor,
  `map` en Go, `HashMap<Long, Integer>` en Java, `Dictionary<long, int>` en C#, `Table` en Nim,
  `dict` en Python. C n'en a pas : une table à adressage ouvert écrite dans le programme (sondage
  linéaire, doublée à moitié pleine, hachage multiplicatif).
- **Une table complète par longueur k**, y compris pour les cinq motifs (on ne compte pas
  seulement le motif cherché), et **la clé recalculée par une boucle de k** à chaque position.
- **Interdit** : la clé glissante (décalage et masque), les tableaux de comptes indexés
  directement par la clé à la place de la table de hachage, les tables spécialisées ou les
  fonctions de hachage choisies pour le benchmark.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`
  (`make check ALGO=knucleotide`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (KNucleotide.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (KNucleotideSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |
