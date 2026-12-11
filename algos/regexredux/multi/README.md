# regexredux : algorithme du tableau multi

Tous les programmes du tableau multi de regexredux suivent **exactement** l'algorithme naïf
ci-dessous : l'algorithme du tableau single (`../single/README.md`), dont les dix tâches sont
partagées entre des threads. Un nouveau programme de `multi/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c`).

## Algorithme

```
T = BENCH_CPU s'il contient un entier positif, sinon le nombre de processeurs logiques

main :
    entrée et seq : comme le single, sur le thread principal
    pour t de 0 à T-1, dans un nouveau thread :
        pour i de 10*t/T à 10*(t+1)/T - 1 : résultats[i] = tâche(i, seq)
    attendre la fin des T threads
    affichage : comme le single

tâche : comme le single (la tâche 0, la chaîne des cinq remplacements, est la plus longue ;
        elle est seule dans son bloc dès que T >= 6)
```

Entrée : la sortie de fasta, sur l'entrée standard. Le tableau multi utilise la taille de
`bench-sizes.txt` (fasta 1 000 000, environ 10 Mo).

## Règles

Les règles du single s'appliquent toutes. En plus :

- **Les threads de la bibliothèque standard du langage**, créés une fois puis attendus :
  `pthread_create`/`pthread_join` en C, `std::thread::scope` en Rust, `std.Thread.spawn`/`join`
  en Zig, `Thread` en Tenor, Java et C#, des goroutines et un `sync.WaitGroup` en Go,
  `std/typedthreads` en Nim, `threading.Thread` en Python.
- **Interdit** : les pools de threads et les bibliothèques de parallélisme, le découpage de la
  séquence entre threads, la répartition dynamique des tâches, et tout autre découpage que les T
  blocs contigus de tâches ci-dessus.
- **Python** : la version CPython par défaut a un verrou global (GIL) ; ses threads n'exécutent
  pas de code Python en même temps.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`, pour toute valeur de
  BENCH_CPU (`make check ALGO=regexredux`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c` | `c/` (main.c) |
| `rust` | `rust/` (src/main.rs) |
| `zig` | `zig/` (main.zig) |
| `tenor` | `tenor/` (RegexRedux.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (RegexRedux.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
