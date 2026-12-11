# threadring : algorithme du tableau multi

Tous les programmes du tableau multi de threadring suivent **exactement** l'algorithme naïf
ci-dessous (celui du Benchmarks Game). Un nouveau programme de `multi/` doit s'y conformer.

Programme de référence : `go/main.go` (label `go`).

## Algorithme

```
503 tâches légères, numérotées de 1 à 503, reliées en anneau par 503 canaux de capacité 1
(la tâche i lit le canal i et écrit dans le canal i+1, la dernière dans le premier)
tâche i : boucle : jeton = lire(entrée) ; si jeton == 0 : signaler i et finir ; écrire(sortie, jeton - 1)
main(n) : écrire n dans le premier canal ; afficher le numéro signalé
```

Arguments : `n` en premier argument. Le tableau multi utilise la taille de `bench-sizes.txt`
(1 000 000).

## Règles

- **Les tâches légères et les canaux de la bibliothèque standard du langage, avec la
  configuration par défaut de leur runtime** : `VirtualThread` et `BlockingQueue` en Tenor,
  goroutines et canaux en Go, threads virtuels et `ArrayBlockingQueue` en Java, tâches `async` et
  `System.Threading.Channels` en C#, `std/asyncdispatch` en Nim, `asyncio` en Python. Rust n'a pas
  de tâches légères standard : il utilise tokio (`#[tokio::main]`, runtime par défaut).
- **C et Zig n'ont pas de tâches légères standard** : ils utilisent les threads système de
  leur bibliothèque standard, avec la configuration par défaut (503 threads système, un canal = un mutex et deux variables de condition) : `pthread` en C,
  `std.Thread` avec `std.Io.Mutex` et `std.Io.Condition` en Zig. Chaque tâche est donc un thread
  du noyau : le coût de leur création et des changements de contexte fait partie du résultat.
- **Pas de `BENCH_CPU`** : le tableau est mesuré à `BENCH_CPU=8` comme les autres, mais le
  nombre de threads porteurs est celui du runtime par défaut.
- **Chaque passage du jeton passe par un canal** : interdit de passer la main directement à la
  tâche suivante, ou de remplacer l'anneau par une boucle.
- La sortie doit être identique à `expected.txt` (`make check ALGO=threadring`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `rust` | `rust/` (src/main.rs, tokio) |
| `tenor` | `tenor/` (ThreadRing.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (threadring.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
| `c` | `c/` (main.c, pthreads) |
| `zig` | `zig/` (main.zig, std.Thread) |
