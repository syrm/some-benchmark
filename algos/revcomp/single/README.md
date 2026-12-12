# revcomp : algorithme du tableau single

Tous les programmes du tableau single de revcomp suivent **exactement** l'algorithme naïf
ci-dessous. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c-single`).

## Algorithme

```
COMP[b] = b pour tout octet, sauf :
    ACBDGHKMNSRUTWVY et acbdghkmnsrutwvy  ->  TGVHCDMKNSYAAWBR (majuscules dans les deux cas)

remplir(seq, len, out, first, last) :            -- lignes de sortie first … last-1
    pour l de first à last-1 :
        fin = min(60 * (l+1), len)
        pour i de 60*l à fin-1 : out[i + l] = COMP[seq[len-1-i]]
        out[fin + l] = '\n'

vider(seq, len) :
    L = (len + 59) / 60 ; out = tableau de len + L octets
    remplir(seq, len, out, 0, L)
    écrire out en une fois

main :
    lire toute l'entrée standard dans un tableau d'octets
    pour chaque ligne :
        si elle commence par '>' : vider la séquence précédente s'il y en a une,
                                   puis écrire la ligne telle quelle (avec son '\n')
        sinon : ajouter ses octets, sans le '\n', à la séquence en cours
    vider la dernière séquence
```

Entrée : la sortie de fasta, sur l'entrée standard. Le tableau single utilise la taille de
`bench-sizes.txt` (fasta 25 000 000, environ 254 Mo).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Une recherche dans la table COMP par nucléotide**, en lisant la séquence à l'envers.
- **L'entrée est lue en entier par la fonction ou la boucle de lecture standard** du langage,
  puis découpée en lignes ; la sortie d'une séquence est écrite en une seule écriture.
- **Interdit** : les instructions vectorielles, la table de deux octets à la fois, le
  retournement sur place en partant des deux bouts, la lecture et le traitement en parallèle,
  `mmap`, et les sorties par morceaux en ordre inverse.
- La sortie doit être identique octet par octet à `expected.txt` et à celle de `c-single`
  (`make check ALGO=revcomp`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (ReverseComplement.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (RevCompSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |
