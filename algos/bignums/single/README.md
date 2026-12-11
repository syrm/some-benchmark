# bignums : algorithme du tableau single

Tous les programmes du tableau single de bignums suivent **exactement** l'algorithme naïf
ci-dessous. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c-single`).

## Algorithme

Quatre calculs sur des entiers multiprécision, chacun converti en texte décimal :

```
factorielle : f = 1 ; pour k de 2 à 6000 : f = f * k
              ligne "6000!: {nombre de chiffres} digits, sum {somme des chiffres}"
fibonacci   : a = 0 ; b = 1 ; répéter 100000 fois : (a, b) = (b, a + b)
              ligne "fib(100000): {nombre de chiffres} digits, last {20 derniers chiffres}"
racine de 2 : s = 2 * 10^2000 ; x = 14 * 10^999 (1,4) ; répéter 12 fois : x = (x + s / x) / 2
              ligne "sqrt(2): {t[0]}.{t[1..10]} ... {20 derniers chiffres}", t = texte de x
e           : term = 10^1010 ; e = term ; pour k de 1 à 459 : term = term / k ; e = e + term
              e = e / 10^10 ; ligne "e: …" comme la racine de 2
(divisions entières tronquées)

main(r) : répéter r fois les quatre calculs ; afficher les quatre lignes du dernier tour
```

Arguments : `r` en premier argument (1 si absent). Le tableau single utilise la taille de
`bench-sizes.txt` (20).

Les anciens programmes calculaient la racine de 2 et e en décimaux à 1010 chiffres
(`BigDecimal`) ; seuls Java et Tenor en ont dans leur bibliothèque standard. Les versions
entières ci-dessus donnent exactement la même sortie (`expected.txt`).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Les entiers multiprécision standard du langage** : `tenor.math.BigInteger` en Tenor,
  `std.math.big.int.Managed` en Zig, `math/big` en Go, `java.math.BigInteger` en Java,
  `System.Numerics.BigInteger` en C#, `int` en Python. C et Nim n'en ont pas : ils appellent GMP
  (`mpz_t`, déclarations dans le programme pour Nim). Rust n'en a pas non plus : il utilise la
  bibliothèque `num-bigint`.
- **Les opérations ci-dessus, dans cet ordre** ; une multiplication ou une division par un petit
  entier peut passer par la fonction de la bibliothèque prévue pour cela (`mpz_mul_ui`…).
- **Interdit** : la factorielle par découpage binaire, le doublement rapide de Fibonacci, la
  conversion décimale écrite à la main, et le calcul fait une seule fois pour les r tours.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`
  (`make check ALGO=bignums`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (Bignums.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (BignumsSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |
