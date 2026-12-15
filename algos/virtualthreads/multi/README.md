# virtualthreads : algorithme du tableau multi

Tous les programmes du tableau multi de virtualthreads suivent **exactement** l'algorithme naïf
ci-dessous. Un nouveau programme de `multi/` doit s'y conformer.

Programme de référence : `go/main.go` (label `go`).

## Algorithme

```
main(n) :
    lancer n tâches légères ; la tâche i (0 ≤ i < n) :
        rend la main 10 fois (yield du runtime)
        dort 1 ms
        ajoute i à une somme partagée (atomique ou équivalent)
    attendre les n tâches
    afficher "virtual threads: {n}, sum: {somme}"
```

Arguments : `n` en premier argument. Le tableau multi utilise la taille de `bench-sizes.txt`
(1 000 000).

## Règles

- **Les tâches légères et les canaux de la bibliothèque standard du langage, avec la
  configuration par défaut de leur runtime** : `VirtualThread` et `BlockingQueue` en Tenor,
  goroutines et canaux en Go, threads virtuels et `ArrayBlockingQueue` en Java, tâches `async` et
  `System.Threading.Channels` en C# et `std/asyncdispatch` en Nim. Rust n'a pas
  de tâches légères standard : il utilise tokio (`#[tokio::main]`, runtime par défaut).
- **C n'a pas de tâches légères standard** : il utilise libuv (†), la boucle d'événements de
  référence de C (Node.js, Julia, Neovim), avec sa boucle par défaut sur un thread : chaque tâche est un minuteur libuv mené par son callback : 10 minuteurs de 0 ms pour rendre la main, un de 1 ms pour dormir.
  Une tâche est la machine à états qu'un compilateur fait d'une fonction `async`, écrite à la main ;
  l'ordonnancement reste celui de libuv.
- **Zig n'a pas de tâches légères utilisables** : `std.Io.Evented` (fibers sur io_uring ou Grand
  Central Dispatch) existe dans la bibliothèque standard, mais ne compile pas en Zig 0.17.1. Zig
  utilise donc libuv (†) comme C, appelé par lien direct (`extern fn`, comme libzstd dans zstd),
  avec le même programme. À reprendre avec `std.Io.Evented` quand il compilera.
- **Pas de `BENCH_CPU`** : le tableau est mesuré avec le même `BENCH_CPU` que les autres (3 pour le
  rapport publié), mais le nombre de threads porteurs est celui du runtime par défaut.
- **Une tâche par i, toutes lancées avant d'attendre** : pas de lots, pas de pool limité.
- La sortie doit être identique à `expected.txt` (`make check ALGO=virtualthreads`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `rust` | `rust/` (src/main.rs, tokio) |
| `tenor` | `tenor/` (VirtualThreads.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (virtualthreads.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `c` | `c/` (main.c, libuv) |
| `zig` | `zig/` (main.zig, libuv) |
