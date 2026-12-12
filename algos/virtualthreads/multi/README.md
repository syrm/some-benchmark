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
(100 000).

## Règles

- **Les tâches légères et les canaux de la bibliothèque standard du langage, avec la
  configuration par défaut de leur runtime** : `VirtualThread` et `BlockingQueue` en Tenor,
  goroutines et canaux en Go, threads virtuels et `ArrayBlockingQueue` en Java, tâches `async` et
  `System.Threading.Channels` en C#, `std/asyncdispatch` en Nim, `asyncio` en Python. Rust n'a pas
  de tâches légères standard : il utilise tokio (`#[tokio::main]`, runtime par défaut).
- **C et Zig n'ont pas de tâches légères standard** : ils utilisent les threads système de
  leur bibliothèque standard, avec la configuration par défaut (un thread système détaché par tâche, `sched_yield`/`std.Thread.yield`, attente par compteur sous mutex et variable de condition) : `pthread` en C,
  `std.Thread` avec `std.Io.Mutex` et `std.Io.Condition` en Zig. Chaque tâche est donc un thread
  du noyau : le coût de leur création et des changements de contexte fait partie du résultat.
- **Pas de `BENCH_CPU`** : le tableau est mesuré à `BENCH_CPU=8` comme les autres, mais le
  nombre de threads porteurs est celui du runtime par défaut.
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
| `python` | `python/` (main.py) |
| `c` | `c/` (main.c, pthreads) |
| `zig` | `zig/` (main.zig, std.Thread) |
