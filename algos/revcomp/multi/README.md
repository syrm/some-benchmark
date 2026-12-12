# revcomp : algorithme du tableau multi

Tous les programmes du tableau multi de revcomp suivent **exactement** l'algorithme naïf
ci-dessous : l'algorithme du tableau single (`../single/README.md`), dont le remplissage de la
sortie de chaque séquence est partagé entre des threads. Un nouveau programme de `multi/` doit s'y
conformer.

Programme de référence : `c/main.c` (label `c`).

## Algorithme

```
T = BENCH_CPU s'il contient un entier positif, sinon le nombre de processeurs logiques

vider(seq, len) :
    L = (len + 59) / 60 ; out = tableau de len + L octets
    pour t de 0 à T-1, dans un nouveau thread : remplir(seq, len, out, L*t/T, L*(t+1)/T)
    attendre la fin des T threads
    écrire out en une fois

remplir, main : comme le single (lecture, découpage en lignes et écriture sur le thread principal)
```

Entrée : la sortie de fasta, sur l'entrée standard. Le tableau multi utilise la taille de
`bench-sizes.txt` (fasta 25 000 000, environ 254 Mo).

## Règles

Les règles du single s'appliquent toutes. En plus :

- **Les threads de la bibliothèque standard du langage**, créés puis attendus pour chaque
  séquence : `pthread_create`/`pthread_join` en C, `std::thread::scope` en Rust,
  `std.Thread.spawn`/`join` en Zig, `Thread` en Tenor, Java et C#, des goroutines et un
  `sync.WaitGroup` en Go, `std/typedthreads` en Nim, `threading.Thread` en Python.
- **Interdit** : les pools de threads et les bibliothèques de parallélisme, la lecture ou
  l'écriture recouvertes par le calcul, une séquence par thread, et tout autre découpage que les
  T blocs contigus de lignes de sortie ci-dessus.
- **Python** : la version CPython par défaut a un verrou global (GIL) ; ses threads n'exécutent
  pas de code Python en même temps.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`, pour toute valeur de
  BENCH_CPU (`make check ALGO=revcomp`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c` | `c/` (main.c) |
| `rust` | `rust/` (src/main.rs) |
| `zig` | `zig/` (main.zig) |
| `tenor` | `tenor/` (ReverseComplement.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (RevComp.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
