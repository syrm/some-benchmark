# fasta : algorithme du tableau multi

Tous les programmes du tableau multi de fasta suivent **exactement** l'algorithme naïf ci-dessous :
l'algorithme du tableau single (`../single/README.md`), dont le choix des nucléotides est partagé
entre des threads, bloc par bloc. Un nouveau programme de `multi/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c`).

## Algorithme

Le générateur pseudo-aléatoire est séquentiel : chaque valeur dépend de la précédente. Seul le
choix des nucléotides (la recherche linéaire dans les probabilités cumulées) est donc partagé.

```
T = BENCH_CPU s'il contient un entier positif, sinon le nombre de processeurs logiques
B = 1024 lignes de 60 nucléotides par bloc

repeat(en-tête, count) : comme le single, sur le thread principal

random_fasta(en-tête, symboles, probabilités, count) :
    cumul et en-tête : comme le single
    tant que count > 0 :
        m = min(count, 60 * B) ; L = (m + 59) / 60 lignes
        r[i] = random() pour i < m                       -- thread principal, dans l'ordre
        pour t de 0 à T-1, dans un nouveau thread :
            lignes l de L*t/T (inclus) à L*(t+1)/T (exclu) :
                ses nucléotides (60, ou moins pour la dernière) : recherche linéaire du single sur r
                rangés dans le tampon du bloc à l'octet 61*l, suivis de '\n'
        attendre la fin des T threads
        écrire les m + L octets du bloc ; count = count - m

main(n) : comme le single
```

Arguments : `n` en premier argument (1000 si absent). Le tableau multi utilise la taille de
`bench-sizes.txt` (25 000 000).

## Règles

Les règles du single s'appliquent toutes : un pas du générateur par nucléotide, une recherche
linéaire par nucléotide dans les probabilités cumulées, pas de table précalculée des 139 968
valeurs, pas de saut en avant du générateur. En plus :

- **Les threads de la bibliothèque standard du langage**, créés puis attendus à chaque bloc :
  `pthread_create`/`pthread_join` en C, `std::thread::scope` en Rust, `std.Thread.spawn`/`join`
  en Zig, `Thread` en Tenor, Java et C#, des goroutines et un `sync.WaitGroup` en Go,
  `std/typedthreads` en Nim, `threading.Thread` en Python.
- **Interdit** : les pools de threads et les bibliothèques de parallélisme, plusieurs générateurs
  (un par thread, avec saut en avant), un pipeline (générateur, convertisseurs et écrivain qui
  tournent en même temps) et tout autre découpage que les T blocs contigus de lignes ci-dessus.
- **Python** : la version CPython par défaut a un verrou global (GIL) ; ses threads n'exécutent
  pas de code Python en même temps.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`, pour toute valeur de
  BENCH_CPU (`make check ALGO=fasta`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c` | `c/` (main.c) |
| `rust` | `rust/` (src/main.rs) |
| `zig` | `zig/` (main.zig) |
| `tenor` | `tenor/` (Fasta.tenor) |
| `go` | `go/` (main.go) |
| `java` | `java/` (Fasta.java) |
| `csharp` | `csharp/` (Program.cs) |
| `nim` | `nim/` (main.nim) |
| `python` | `python/` (main.py) |
