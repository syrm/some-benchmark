# fannkuchredux : algorithme du tableau multi

Tous les programmes du tableau multi de fannkuchredux suivent **exactement** l'algorithme naïf
ci-dessous : l'algorithme du tableau single (`../single/README.md`), dont les n! permutations sont
partagées entre des threads. Un nouveau programme de `multi/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c`).

## Algorithme

Les permutations sont numérotées de 0 à n!-1 dans l'ordre où le générateur du single les produit.

```
T = BENCH_CPU s'il contient un entier positif, sinon le nombre de processeurs logiques

bloc(first, last) :                         -- permutations d'indice first … last-1
    si first >= last : renvoyer (0, 0)
    état du générateur à l'indice first (système factoriel) :
        perm1[i] = i pour i < n ; idx = first ; f = (n-1)!
        pour i de n-1 à 1 :
            d = idx / f ; idx = idx mod f
            count[i] = i + 1 - d
            répéter d fois : p0 = perm1[0] ; perm1[j] = perm1[j+1] pour j < i ; perm1[i] = p0
            f = f / i
        r = 1
    pour p de first à last-1 :
        flips de perm1, comme le single (copie dans perm, retournements élément par élément)
        maxFlips = max(maxFlips, flips)
        checksum = checksum + (flips si p est pair, sinon -flips)      -- p : indice global
        si p + 1 == last : renvoyer (checksum, maxFlips)
        permutation suivante : la boucle du single (rotation, count[r] - 1, r + 1)
        tant que r != 1 : count[r-1] = r ; r = r - 1

main(n) :
    pour t de 0 à T-1, dans un nouveau thread : bloc(n!*t/T, n!*(t+1)/T)
    attendre la fin des T threads
    checksum = somme des checksums ; maxFlips = maximum des maxFlips
    afficher "{checksum}\nPfannkuchen({n}) = {maxFlips}\n"
```

Arguments : `n` en premier argument (11 si absent). Le tableau multi utilise la taille de
`bench-sizes.txt` (12). Le checksum est calculé sur 64 bits.

## Règles

Les règles de calcul du single s'appliquent toutes : la permutation copiée puis retournée élément
par élément, pas de vecteur, de table de mélange, d'entier compacté ni de déroulage. En plus :

- **Les threads de la bibliothèque standard du langage**, créés une fois puis attendus :
  `pthread_create`/`pthread_join` en C, `std::thread::scope` en Rust, `std.Thread.spawn`/`join`
  en Zig, `Thread` en Tenor, Java et C#, des goroutines et un `sync.WaitGroup` en Go,
  `std/typedthreads` en Nim, `threading.Thread` en Python.
- **Interdit** : les pools de threads et les bibliothèques de parallélisme (rayon, OpenMP,
  `Parallel.For`, `ExecutorService`, `multiprocessing`…), le découpage dynamique (compteur
  atomique de blocs) et tout autre découpage que les T blocs contigus d'indices ci-dessus.
- **Python** : la version CPython par défaut a un verrou global (GIL) ; ses threads n'exécutent
  pas de code Python en même temps.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`, pour toute valeur de
  BENCH_CPU (`make check ALGO=fannkuchredux`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c` | `c/` (main.c) |
| `rust` | `rust/` (src/main.rs) |
| `zig` | `zig/` (main.zig) |
| `tenor` | `tenor/` (FannkuchRedux.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (FannkuchRedux.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
