# fannkuchredux : algorithme du tableau single

Tous les programmes du tableau single de fannkuchredux suivent **exactement** l'algorithme naïf
ci-dessous. Le tableau compare donc les langages et leurs compilateurs, pas des astuces
d'implémentation. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (`c-single`).

## Algorithme

```
perm, perm1, count : tableaux de 16 entiers ; maxFlips = checksum = permCount = 0 ; r = n
perm1[i] = i pour i < n

boucle :
    tant que r != 1 :  count[r-1] = r ; r = r - 1
    perm = copie de perm1 (n éléments)

    flips = 0                                   -- retournements de la permutation
    tant que (k = perm[0]) != 0 :
        échanger perm[i] et perm[k-i] pour i de 0 à (k+1)/2 - 1
        flips = flips + 1
    maxFlips = max(maxFlips, flips)
    checksum = checksum + (flips si permCount est pair, sinon -flips)

    boucle :                                    -- permutation suivante (ordre de comptage)
        si r == n : afficher "{checksum}\nPfannkuchen({n}) = {maxFlips}\n" et terminer
        p0 = perm1[0] ; perm1[i] = perm1[i+1] pour i < r ; perm1[r] = p0
        count[r] = count[r] - 1
        si count[r] > 0 : sortir de cette boucle
        r = r + 1
    permCount = permCount + 1
```

Arguments : `n` en premier argument (11 si absent). Le tableau single utilise la taille de
`bench-sizes.txt` (10).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`, pas de découpage en blocs.
- **Toutes les permutations sont parcourues dans l'ordre de comptage ci-dessus**, une par une, y
  compris celles qui commencent par 0 (elles comptent 0 retournement).
- **Les retournements se font élément par élément** dans un tableau d'entiers (des `int`/`int32`).
- **Interdit** : les vecteurs explicites et les shuffles (SIMD, `@Vector`, `vector<…>`,
  intrinsics `pshufb`), une permutation rangée dans un entier (`u64`/`u128` par quartets ou
  octets), les tables de masques précalculées, le déroulement par cycles de permutations
  (paires ou groupes de 6), le calcul sans branche du signe ou de l'avancement, et le saut du
  premier retournement.
- Le compilateur garde ses options habituelles du `README.md` (`-O3`, `-march=native`, LTO…) et
  peut vectoriser de lui-même ce qu'il veut.
- La sortie doit être identique octet par octet à celle de `c-single` (`make check ALGO=fannkuchredux`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (FannkuchRedux.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (FannkuchReduxSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |

## Pourquoi pas les astuces

Les programmes rapides (C #6, Rust #6, Zig 2m, `src/` Tenor) rangent la permutation dans un
registre vectoriel et la retournent avec un `pshufb` et une table de masques. Certains déroulent
en plus les permutations par cycles de 6. Le gain va de 2 à 7 fois, mais chaque programme a ses
propres astuces : le tableau mesurerait le travail fourni pour chaque programme, pas les langages.
Ces variantes restent dans le tableau multithread.
