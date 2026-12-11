# zstd : algorithme du tableau single

Tous les programmes du tableau single de zstd font **exactement** le travail ci-dessous. Ce
benchmark compare des bibliothèques Zstandard plus que des langages : seuls Tenor et Python ont un
codec dans leur bibliothèque standard ; les autres appellent libzstd, l'implémentation de référence.

Programme de référence : `c/main.c` (label `c-single`).

## Algorithme

```
deux corpus déterministes de taille m Mio (générateur 64 bits de c/main.c) :
    text   : phrases de 4 à 19 mots d'un petit vocabulaire, nombres, lignes de 72 colonnes au plus
    binary : enregistrements de 32 octets little-endian
pour chaque corpus :
    afficher "{nom}: {octets} bytes, fnv {FNV-1a 64 bits}"
    pour le niveau 1 puis le niveau 3 :
        un contexte de compression (niveau, somme de contrôle) ; un contexte de décompression réutilisé
        compresser une fois, puis r fois (chronométré) en une seule trame
        décompresser une fois, puis r fois (chronométré) dans un tableau préalloué
        afficher "  level {niveau}: round trip ok" si la sortie est égale au corpus
    (débits sur la sortie d'erreur, non comparés)
```

Arguments : taille des corpus en Mio et nombre d'exécutions chronométrées. Le tableau single
utilise la taille de `bench-sizes.txt` (`2 1`).

## Règles

- **Un seul thread.** Pas de compression multithread de libzstd (`ZSTD_c_nbWorkers` à 0).
- **Le codec Zstandard de la bibliothèque standard** quand il existe : `tenor.util.zstd` en Tenor,
  `compression.zstd` en Python (qui alloue le résultat de chaque décompression). Sinon **libzstd
  du système** par l'interface C du langage : directement en C et en Zig, `zstd-sys` en Rust, cgo
  en Go, P/Invoke en C#, `importc` en Nim, `java.lang.foreign` en Java.
- **Paramètres par défaut du niveau**, somme de contrôle et taille du contenu dans la trame.
- **Interdit** : les dictionnaires, le réglage fin des paramètres, les implémentations écrites pour
  le benchmark.
- La sortie standard doit être identique à `expected.txt` et à celle de `c-single`
  (`make check ALGO=zstd`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (ZstdBench.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (ZstdSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |
