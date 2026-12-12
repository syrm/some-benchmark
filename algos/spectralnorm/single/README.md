# spectralnorm : algorithme du tableau single

Tous les programmes du tableau single de spectralnorm (labels `*-single`) suivent **exactement**
l'algorithme naïf ci-dessous. Le tableau compare donc les langages et leurs compilateurs, pas des
astuces d'implémentation. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (`c-single`).

## Algorithme

```
A(i, j) = 1.0 / ((i + j) * (i + j + 1) / 2 + i + 1)     -- dénominateur en entiers, puis converti en flottant

Av(v) -> out :  pour i de 0 à n-1 :
                    s = 0.0
                    pour j de 0 à n-1 :  s = s + A(i, j) * v[j]
                    out[i] = s

Atv(v) -> out : pareil avec A(j, i)

AtAv(v) -> out : tmp = Av(v) ; out = Atv(tmp)

main(n) :
    u = [1.0] * n ; v = [0.0] * n ; tmp = [0.0] * n
    répéter 10 fois :
        v = AtAv(u)
        u = AtAv(v)
    vBv = somme sur i de u[i] * v[i]      -- une seule somme, dans l'ordre i = 0, 1, …, n-1
    vv  = somme sur i de v[i] * v[i]
    afficher sqrt(vBv / vv) avec 9 décimales, puis un saut de ligne
```

Arguments : `n` en premier argument (5500 si absent). Le tableau single utilise la taille de
`bench-sizes.txt` (2000).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Une division `1.0 / dénominateur` par élément de la matrice.** Interdit : l'inverse approché
  (`rcp`, `rsqrt` + Newton), la réduction de plusieurs colonnes au même dénominateur (la variante
  « rows »), le dénominateur calculé de proche en proche et la mise en cache de la matrice.
- **Une somme scalaire par ligne, dans l'ordre j = 0 … n-1.** Pas de vecteurs explicites (SIMD,
  `@Vector`, `vector<…>`, intrinsics), pas de plusieurs accumulateurs, pas de traitement de
  plusieurs lignes à la fois.
- **Calcul flottant IEEE strict.** Pas de fast-math, pas de réassociation, pas de
  `@setFloatMode(.optimized)`. Le compilateur ne peut donc pas vectoriser la somme. Il garde ses
  options habituelles du `README.md` (`-O3`, `-march=native`, LTO…).
- La sortie doit être identique octet par octet à celle de `c-single` (`make check ALGO=spectralnorm`).

Comment vérifier : dans le binaire, la boucle interne ne contient que des divisions scalaires
(`vdivsd`/`divsd`), ni `vdivpd`, ni `vrsqrtps`/`vrcpps`.

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (Fixed.tenor, SpectralNorm.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (SpectralNormSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |

## Pourquoi pas les astuces

L'astuce « aucune division » (inverse approché en fp32 puis affiné par Newton, programmes C #6 et
Nim #2 du Benchmarks Game, `src/` Tenor) n'est rentable que sur les CPU où `vdivpd` est très lent,
comme l'Ivy Bridge du Benchmarks Game. Sur un Zen 2, elle est 1,7 à 2 fois plus lente que la
division directe. Une astuce qui dépend du CPU fausserait la comparaison, donc aucune n'est
utilisée dans ce tableau. Les variantes optimisées restent dans le tableau multithread.
