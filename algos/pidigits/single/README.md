# pidigits : algorithme du tableau single

Tous les programmes du tableau single de pidigits suivent **exactement** l'algorithme naïf
ci-dessous. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c-single`).

## Algorithme

Le compte-gouttes (spigot) de Gibbons, sur des entiers multiprécision signés :

```
num = 1 ; acc = 0 ; den = 1 ; k = 0 ; i = 0
tant que i < n :
    k = k + 1 ; k2 = 2k + 1
    acc = (acc + 2 * num) * k2
    den = den * k2
    num = num * k
    si num > acc : continuer
    d3 = (3 * num + acc) / den          -- divisions entières (quotients de nombres positifs)
    d4 = (4 * num + acc) / den
    si d3 != d4 : continuer
    écrire le chiffre d3 ; i = i + 1
    toutes les 10 décimales : écrire "\t:{i}\n"
    acc = (acc - d3 * den) * 10
    num = num * 10
si i n'est pas multiple de 10 : compléter la ligne par des espaces et écrire "\t:{i}\n"
```

Arguments : `n` en premier argument (27 si absent). Le tableau single utilise la taille de
`bench-sizes.txt` (7 500).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Les entiers multiprécision standard du langage** : `tenor.math.BigInteger` en Tenor,
  `std.math.big.int.Managed` en Zig, `math/big` en Go, `java.math.BigInteger` en Java,
  `System.Numerics.BigInteger` en C#, `int` en Python. C et Nim n'en ont pas : ils appellent GMP
  (`mpz_t`, déclarations dans le programme pour Nim). Rust n'en a pas non plus : il utilise la
  bibliothèque `num-bigint` (pure Rust, la plus utilisée).
- **Toutes les opérations ci-dessus, dans cet ordre**, avec les multiplications par un petit
  entier que la bibliothèque propose (`mpz_mul_ui`, `multiply(long)`…) ou, à défaut, par un grand
  entier construit à partir de lui.
- **Interdit** : le test du chiffre sur les mots de poids fort (sans division multiprécision),
  la sortie par lots de chiffres calculés d'avance, et les autres formules de π.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`
  (`make check ALGO=pidigits`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (PiDigits.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (PiDigitsSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |
