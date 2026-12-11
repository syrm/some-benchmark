# spectralnorm : algorithme du tableau multi

Tous les programmes du tableau multi de spectralnorm suivent **exactement** l'algorithme naïf
ci-dessous : l'algorithme du tableau single (`../single/README.md`), dont chaque produit
matrice-vecteur est partagé entre des threads. Le tableau compare donc les langages, leurs
compilateurs et leurs threads, pas des astuces d'implémentation. Un nouveau programme de
`multi/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c`).

## Algorithme

```
T = BENCH_CPU s'il contient un entier positif, sinon le nombre de processeurs logiques

produit(v, out, transposé) :                      -- Av si transposé = faux, Atv sinon
    pour t de 0 à T-1, dans un nouveau thread :
        lignes de n*t/T (inclus) à n*(t+1)/T (exclu), division entière :
            pour chaque ligne i :
                s = 0.0
                pour j de 0 à n-1 :  s = s + A(i, j) * v[j]     (A(j, i) si transposé)
                out[i] = s
    attendre la fin des T threads

main(n) :
    u = [1.0] * n ; v = [0.0] * n ; tmp = [0.0] * n
    répéter 10 fois :
        produit(u, tmp, faux) ; produit(tmp, v, vrai)
        produit(v, tmp, faux) ; produit(tmp, u, vrai)
    vBv, vv et l'affichage : comme le single, sur le thread principal
```

`A(i, j)` est celle du single. Arguments : `n` en premier argument (5500 si absent). Le tableau
multi utilise la taille de `bench-sizes.txt` (5500).

## Règles

Les règles de calcul du single s'appliquent toutes : une division par élément, une somme scalaire
par ligne dans l'ordre j = 0 … n-1, calcul flottant IEEE strict, pas de SIMD explicite. Le
résultat est donc identique à celui du single, quel que soit T. En plus :

- **Les threads de la bibliothèque standard du langage**, créés puis attendus à chaque produit
  (un fork-join par produit) : `pthread_create`/`pthread_join` en C, `std::thread::scope` en Rust,
  `std.Thread.spawn`/`join` en Zig, `Thread` en Tenor, Java et C#, des goroutines et un
  `sync.WaitGroup` en Go, `std/typedthreads` en Nim, `threading.Thread` en Python.
- **Interdit** : les pools de threads et les bibliothèques de parallélisme (rayon, OpenMP,
  `Parallel.For`, `ExecutorService`, `multiprocessing`…), les barrières ou synchronisations écrites
  à la main, le découpage dynamique (compteur atomique de lignes) et tout autre découpage que les
  T blocs contigus ci-dessus.
- **Python** : la version CPython par défaut a un verrou global (GIL) ; ses threads n'exécutent
  pas de code Python en même temps. C'est la mesure de ce que donnent les threads standard du
  langage, pas un défaut du programme.
- La sortie doit être identique octet par octet à `expected.txt` et à celle de `c-single`, pour
  toute valeur de BENCH_CPU (`make check ALGO=spectralnorm`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c` | `c/` (main.c) |
| `rust` | `rust/` (src/main.rs) |
| `zig` | `zig/` (main.zig) |
| `tenor` | `tenor/` (Fixed.tenor, SpectralNorm.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (SpectralNorm.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
