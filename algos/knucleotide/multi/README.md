# knucleotide : algorithme du tableau multi

Tous les programmes du tableau multi de knucleotide suivent **exactement** l'algorithme naïf
ci-dessous : l'algorithme du tableau single (`../single/README.md`), dont le comptage de chaque
longueur k est partagé entre des threads. Un nouveau programme de `multi/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c`).

## Algorithme

```
T = BENCH_CPU s'il contient un entier positif, sinon le nombre de processeurs logiques

table_de(seq, k) :
    P = len - k + 1 positions
    pour t de 0 à T-1, dans un nouveau thread :
        table[t] = table vide ; compter(seq, k, P*t/T, P*(t+1)/T, table[t])
    attendre la fin des T threads
    pour t de 1 à T-1 : ajouter chaque entrée de table[t] à table[0]
    renvoyer table[0]

compter, fréquences, main : comme le single
```

Entrée : la sortie de fasta, sur l'entrée standard. Le tableau multi utilise la taille de
`bench-sizes.txt` (fasta 2 500 000).

## Règles

Les règles du single s'appliquent toutes (une table de hachage standard par thread). En plus :

- **Les threads de la bibliothèque standard du langage**, créés puis attendus pour chaque
  longueur k : `pthread_create`/`pthread_join` en C, `std::thread::scope` en Rust,
  `std.Thread.spawn`/`join` en Zig, `Thread` en Tenor, Java et C#, des goroutines et un
  `sync.WaitGroup` en Go, `std/typedthreads` en Nim, `threading.Thread` en Python.
- **Interdit** : les pools de threads, les tables partagées ou concurrentes, une longueur k par
  thread, et tout autre découpage que les T blocs contigus de positions ci-dessus.
- **Python** : la version CPython par défaut a un verrou global (GIL) ; ses threads n'exécutent
  pas de code Python en même temps.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`, pour toute valeur de
  BENCH_CPU (`make check ALGO=knucleotide`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c` | `c/` (main.c) |
| `rust` | `rust/` (src/main.rs) |
| `zig` | `zig/` (main.zig) |
| `tenor` | `tenor/` (KNucleotide.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (KNucleotide.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
