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
(5 000 000).

## Règles

- **Les tâches légères et les canaux de la bibliothèque standard du langage, avec la
  configuration par défaut de leur runtime** : `VirtualThread` et `BlockingQueue` en Tenor,
  goroutines et canaux en Go, threads virtuels et `ArrayBlockingQueue` en Java, tâches `async` et
  `System.Threading.Channels` en C# et `std/asyncdispatch` en Nim. Rust n'a pas
  de tâches légères standard : il utilise tokio (`#[tokio::main]`, runtime par défaut).
- **C n'a pas de tâches légères standard** : il utilise libuv (†), la boucle d'événements de
  référence de C (Node.js, Julia, Neovim), avec sa boucle par défaut sur un thread : 503 tâches, chacune un minuteur libuv mené par son callback ; écrire dans un canal y range le jeton et réveille son lecteur par un minuteur de 0 ms.
  Une tâche est la machine à états qu'un compilateur fait d'une fonction `async`, écrite à la main ;
  l'ordonnancement reste celui de libuv.
- **Zig n'a pas de tâches légères utilisables** : `std.Io.Evented` (fibers sur io_uring ou Grand
  Central Dispatch) existe dans la bibliothèque standard, mais ne compile pas en Zig 0.17.1. Zig
  utilise donc libuv (†) comme C, appelé par lien direct (`extern fn`, comme libzstd dans zstd),
  avec le même programme. À reprendre avec `std.Io.Evented` quand il compilera.
- **Pas de `BENCH_CPU`** : le tableau est mesuré avec le même `BENCH_CPU` que les autres (3 pour le
  rapport publié), mais le nombre de threads porteurs est celui du runtime par défaut.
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
| `c` | `c/` (main.c, libuv) |
| `zig` | `zig/` (main.zig, libuv) |
