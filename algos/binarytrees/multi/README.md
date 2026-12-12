# binarytrees : algorithme du tableau multi

Tous les programmes du tableau multi de binarytrees suivent **exactement** l'algorithme naïf
ci-dessous : l'algorithme du tableau single (`../single/README.md`), dont les arbres de chaque
profondeur sont partagés entre des threads. Un nouveau programme de `multi/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c`).

## Algorithme

```
T = BENCH_CPU s'il contient un entier positif, sinon le nombre de processeurs logiques

main(n) :
    arbre d'étirement, puis longLived : comme le single, sur le thread principal
    pour d = minD, minD+2, …, maxD :
        it = 2^(maxD - d + minD)
        pour t de 0 à T-1, dans un nouveau thread :
            répéter it*(t+1)/T - it*t/T fois :  a = make(d) ; c_t = c_t + check(a) ; libérer a
        attendre la fin des T threads ; c = c_0 + … + c_{T-1}
        afficher "{it}\t trees of depth {d}\t check: {c}"
    afficher la ligne de longLived, comme le single
```

`make`, `check` et la libération sont ceux du single. Arguments : `n` en premier argument (21 si
absent). Le tableau multi utilise la taille de `bench-sizes.txt` (19).

## Règles

Les règles du single s'appliquent toutes : une allocation par nœud avec la gestion de la mémoire
par défaut du langage (`malloc`, `Box`, `c_allocator`, ramasse-miettes, ORC, comptage de
références), le nœud avant ses enfants, chaque arbre libéré nœud par nœud ou laissé au
ramasse-miettes ; pas de pool, d'arène ni de région. Chaque arbre est construit, vérifié et
libéré par le même thread. En plus :

- **Les threads de la bibliothèque standard du langage**, créés puis attendus à chaque
  profondeur : `pthread_create`/`pthread_join` en C, `std::thread::scope` en Rust,
  `std.Thread.spawn`/`join` en Zig, `Thread` en Tenor, Java et C#, des goroutines et un
  `sync.WaitGroup` en Go, `std/typedthreads` en Nim, `threading.Thread` en Python.
- **Interdit** : les pools de threads et les bibliothèques de parallélisme (rayon, OpenMP,
  `Parallel.For`, `ExecutorService`, `multiprocessing`…), le découpage dynamique, un allocateur
  par thread choisi par le programme, et tout réglage du ramasse-miettes.
- **Python** : la version CPython par défaut a un verrou global (GIL) ; ses threads n'exécutent
  pas de code Python en même temps.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`, pour toute valeur de
  BENCH_CPU (`make check ALGO=binarytrees`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c` | `c/` (main.c) |
| `rust` | `rust/` (src/main.rs) |
| `zig` | `zig/` (main.zig) |
| `tenor` | `tenor/` (BinaryTrees.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (BinaryTrees.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
