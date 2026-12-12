# regexredux : algorithme du tableau single

Tous les programmes du tableau single de regexredux suivent **exactement** l'algorithme naïf
ci-dessous. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c-single`).

## Algorithme

```
VARIANTES = agggtaaa|tttaccct, [cgt]gggtaaa|tttaccc[acg], a[act]ggtaaa|tttacc[agt]t,
            ag[act]gtaaa|tttac[agt]ct, agg[act]taaa|ttta[agt]cct, aggg[acg]aaa|ttt[cgt]ccct,
            agggt[cgt]aa|tt[acg]accct, agggta[cgt]a|t[acg]taccct, agggtaa[cgt]|[acg]ttaccct
IUB = tHa[Nt] -> <4>, aND|caN|Ha[DS]|WaS -> <3>, a[NSt]|BY -> <2>, <[^>]*> -> |, \|[^|][^|]*\| -> -

compter(motif, s)          : nombre de correspondances disjointes de motif dans s, de gauche à droite
remplacer(motif, r, s)     : s où chaque correspondance disjointe de motif est remplacée par r
                             (chaque motif est compilé à son utilisation)

tâche(0, seq) : s = seq ; pour (motif, r) dans IUB, dans l'ordre : s = remplacer(motif, r, s)
                renvoyer longueur(s)
tâche(i, seq) : compter(VARIANTES[i-1], seq)               -- i de 1 à 9

main :
    entrée = toute l'entrée standard
    seq = remplacer(">.*\n|\n", "", entrée)                 -- en-têtes et retours à la ligne
    résultats[i] = tâche(i, seq) pour i de 1 à 9, puis résultats[0] = tâche(0, seq)
    afficher "{VARIANTES[i-1]} {résultats[i]}\n" pour i de 1 à 9
    afficher "\n{longueur(entrée)}\n{longueur(seq)}\n{résultats[0]}\n"
```

Entrée : la sortie de fasta, sur l'entrée standard. Le tableau single utilise la taille de
`bench-sizes.txt` (fasta 500 000, environ 5 Mo).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **La bibliothèque d'expressions régulières standard du langage, avec ses options par défaut** :
  `regex` (bibliothèque du projet Rust, API `bytes`) en Rust, `tenor.util.regex` en Tenor,
  `regexp` en Go, `java.util.regex` en Java, `System.Text.RegularExpressions` en C# (sans
  `RegexOptions.Compiled`), `std/re` en Nim, `re` en Python. C et Zig n'en ont pas dans leur
  bibliothèque standard : ils appellent `regex.h` (POSIX, syntaxe étendue) de la libc, où le motif
  de nettoyage s'écrit `>[^\n]*\n|\n` (le `.` POSIX accepte le retour à la ligne).
- **Interdit** : PCRE et sa compilation JIT ailleurs que dans la bibliothèque standard, les
  automates écrits à la main, le remplacement des motifs par des recherches de chaînes, le
  découpage de la séquence en morceaux, et le partage d'un motif compilé entre les tâches.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`
  (`make check ALGO=regexredux`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (RegexRedux.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (RegexReduxSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |
