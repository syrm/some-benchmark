# fasta : algorithme du tableau single

Tous les programmes du tableau single de fasta suivent **exactement** l'algorithme naïf
ci-dessous. Le tableau compare donc les langages, leurs compilateurs et leur bibliothèque
d'entrées-sorties, pas des astuces d'implémentation. Un nouveau programme `-single` doit s'y
conformer.

Programme de référence : `c/main.c` (`c-single`).

## Algorithme

```
IM = 139968, IA = 3877, IC = 29573, seed = 42 (entiers non signés 32 bits)

random() :  seed = (seed * IA + IC) % IM ; renvoyer seed / IM      -- division en flottant 64 bits

repeat(en-tête, count) :              -- la séquence ALU répétée, en lignes de 60
    écrire l'en-tête ; pos = 0
    tant que count > 0 :
        n = min(count, 60)
        ligne[i] = ALU[pos], pos = pos + 1 (revient à 0 au bout de ALU), pour i < n
        ligne[n] = '\n' ; écrire les n + 1 octets de la ligne ; count = count - n

random_fasta(en-tête, symboles, probabilités, count) :
    cumul[i] = p[0] + … + p[i]         -- sommés dans l'ordre, en flottant 64 bits
    écrire l'en-tête
    tant que count > 0 :
        n = min(count, 60)
        pour i < n :
            r = random() ; j = 0
            tant que j < k-1 et r >= cumul[j] : j = j + 1
            ligne[i] = symboles[j]
        ligne[n] = '\n' ; écrire les n + 1 octets de la ligne ; count = count - n

main(n) :
    repeat(">ONE Homo sapiens alu\n", 2n)
    random_fasta(">TWO IUB ambiguity codes\n", "acgtBDHKMNRSVWY", IUB, 3n)
    random_fasta(">THREE Homo sapiens frequency\n", "acgt", HOMO, 5n)   -- même générateur, qui continue
```

Les tables IUB et HOMO sont celles de `c/main.c`. Arguments : `n` en premier argument
(1000 si absent). Le tableau single utilise la taille de `bench-sizes.txt` (25 000 000).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Un seul générateur, avancé d'un pas par nucléotide**, dans l'ordre de la sortie.
- **La recherche du symbole est linéaire et s'arrête au premier cumul qui dépasse `r`.**
- **La sortie passe par l'écrivain tamponné standard du langage, avec sa taille par défaut, et
  une écriture par ligne** : `stdout` de la libc en C et en Nim, `BufWriter` en Rust,
  `bufio.Writer` en Go, `BufferedOutputStream` en Java, `BufferedStream` en C#, `System.out` en
  Tenor. Zig n'a pas de taille par défaut : il utilise le tampon de 64 KiB du bloc de
  compatibilité Zig 0.17.
- **Interdit** : les tables de sélection précalculées (une entrée par valeur du générateur), les
  seuils entiers à la place des comparaisons flottantes, le générateur sur plusieurs voies ou avec
  saut en avant (jump-ahead), la recherche sans branche, le déroulement de la ligne, la sortie
  préparée par gros blocs, et les écritures directes sur le descripteur sans tampon standard.
- La sortie doit être identique octet par octet à celle de `c-single` (`make check ALGO=fasta`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (Fasta.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (FastaSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |

## Pourquoi pas les astuces

Les programmes rapides précalculent le symbole de chacune des 139 968 valeurs du générateur (C #3),
ou font avancer 12 générateurs en parallèle avec un saut en avant exact (les variantes « jump »).
Ils sont plusieurs fois plus rapides, mais ils mesurent ces astuces et pas les langages. Les
variantes multithread (`*-jump`, `tenor-threads*`, `rust-7`, `rust-9`…) restent dans le tableau
multithread.
