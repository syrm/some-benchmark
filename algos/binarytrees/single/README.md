# binarytrees : algorithme du tableau single

Tous les programmes du tableau single de binarytrees suivent **exactement** l'algorithme naïf
ci-dessous. Le tableau compare donc les langages, leurs compilateurs et leur gestion de la mémoire
par défaut, pas des stratégies d'allocation. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (`c-single`).

## Algorithme

```
Node = { left, right }                         -- deux références, rien d'autre

make(d) :  n = nouveau Node (une allocation)
           si d > 0 : n.left = make(d-1) ; n.right = make(d-1)    -- gauche puis droite
           sinon    : n.left = n.right = vide
           renvoyer n

check(n) : 1 si n.left est vide, sinon 1 + check(n.left) + check(n.right)

main(n) :
    minD = 4 ; maxD = max(minD + 2, n) ; stretch = maxD + 1
    t = make(stretch) ; afficher "stretch tree of depth {stretch}\t check: {check(t)}" ; libérer t
    longLived = make(maxD)
    pour d = minD, minD+2, …, maxD :
        it = 2^(maxD - d + minD) ; c = 0
        répéter it fois :  t = make(d) ; c = c + check(t) ; libérer t
        afficher "{it}\t trees of depth {d}\t check: {c}"
    afficher "long lived tree of depth {maxD}\t check: {check(longLived)}"
```

Arguments : `n` en premier argument (21 si absent). Le tableau single utilise la taille de
`bench-sizes.txt` (17).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Une allocation par nœud, avec la gestion de la mémoire par défaut du langage** :
  `malloc`/`free` en C, `Box` (l'allocateur global par défaut, donc le `malloc` système) en Rust,
  `std.heap.c_allocator` en Zig (le même `malloc`), `new` (le comptage de références du runtime)
  en Tenor. Un langage à ramasse-miettes garde son GC par défaut, sans réglage.
- **Chaque arbre est libéré dès qu'il a été vérifié, nœud par nœud.** Ce sont les `free` explicites,
  le `drop` récursif, ou la fin de la dernière référence.
- **Interdit** : les pools, arènes, régions, magasins de nœuds (tableaux indexés), allocateurs
  bump ou maison, la réutilisation de la mémoire d'un arbre pour le suivant, et un allocateur
  autre que celui par défaut (jemalloc, mimalloc…).
- Un nœud ne contient que ses deux enfants (pas d'allocateur ni de valeur en plus).
- La sortie doit être identique octet par octet à celle de `c-single` (`make check ALGO=binarytrees`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (BinaryTrees.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (BinaryTreesSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |

## Pourquoi pas les pools et les arènes

Les programmes les plus rapides du Benchmarks Game allouent chaque arbre dans un pool (APR en C,
bumpalo en Rust) et le libèrent d'un coup. Ça va 5 à 8 fois plus vite que l'allocation par nœud,
mais on mesure alors la stratégie d'allocation choisie, pas le langage. Chaque langage en a une
différente (pool maison, arène, régions Tenor, tableau de nœuds), qui ne se compare pas d'un
langage à l'autre. Ces variantes ont leur place hors du tableau single.
