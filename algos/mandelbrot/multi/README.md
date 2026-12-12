# mandelbrot : algorithme du tableau multi

Tous les programmes du tableau multi de mandelbrot suivent **exactement** l'algorithme naïf
ci-dessous : l'algorithme du tableau single (`../single/README.md`), dont les lignes de l'image
sont partagées entre des threads. Un nouveau programme de `multi/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c`).

## Algorithme

```
T = BENCH_CPU s'il contient un entier positif, sinon le nombre de processeurs logiques
image = n * ((n + 7) / 8) octets à 0

pour t de 0 à T-1, dans un nouveau thread :
    lignes y de n*t/T (inclus) à n*(t+1)/T (exclu), division entière :
        chaque pixel de la ligne y calculé comme dans le single, son bit mis dans l'image
attendre la fin des T threads
écrire "P4\n{n} {n}\n" puis l'image entière
```

Arguments : `n` en premier argument (200 si absent). Le tableau multi utilise la taille de
`bench-sizes.txt` (16000).

## Règles

Les règles de calcul du single s'appliquent toutes : chaque pixel seul, en flottant 64 bits
scalaire, test d'échappement après chaque itération, pas de FMA, pas de SIMD explicite. En plus :

- **Les threads de la bibliothèque standard du langage**, créés une fois puis attendus :
  `pthread_create`/`pthread_join` en C, `std::thread::scope` en Rust, `std.Thread.spawn`/`join`
  en Zig, `Thread` en Tenor, Java et C#, des goroutines et un `sync.WaitGroup` en Go,
  `std/typedthreads` en Nim, `threading.Thread` en Python.
- **Interdit** : les pools de threads et les bibliothèques de parallélisme (rayon, OpenMP,
  `Parallel.For`, `ExecutorService`, `multiprocessing`…), le découpage dynamique (compteur
  atomique de lignes) et tout autre découpage que les T blocs contigus ci-dessus.
- **L'image entière est gardée en mémoire** puis écrite en une fois, par le thread principal.
- **Python** : la version CPython par défaut a un verrou global (GIL) ; ses threads n'exécutent
  pas de code Python en même temps.
- La sortie doit être identique octet par octet à `expected.bin` et à celle de `c-single`, pour
  toute valeur de BENCH_CPU (`make check ALGO=mandelbrot`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c` | `c/` (main.c) |
| `rust` | `rust/` (src/main.rs) |
| `zig` | `zig/` (main.zig) |
| `tenor` | `tenor/` (Mandelbrot.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (Mandelbrot.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
