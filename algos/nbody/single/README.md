# nbody : algorithme du tableau single

Tous les programmes du tableau single de nbody suivent **exactement** l'algorithme naïf
ci-dessous. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c-single`).

## Algorithme

```
PI = 3.141592653589793 ; SOLAR_MASS = 4 * PI * PI ; DAYS_PER_YEAR = 365.24
corps : un tableau de 5 enregistrements (x, y, z, vx, vy, vz, masse), flottants 64 bits :
    le Soleil (0, 0, 0, 0, 0, 0, SOLAR_MASS), puis Jupiter, Saturne, Uranus et Neptune
    (vitesses multipliées par DAYS_PER_YEAR, masses par SOLAR_MASS ; valeurs de c/main.c)

advance(dt) :
    pour i de 0 à 4, pour j de i+1 à 4 :
        dx, dy, dz = position(i) - position(j)
        d2 = dx*dx + dy*dy + dz*dz
        mag = dt / (d2 * sqrt(d2))
        vitesse(i) -= (dx, dy, dz) * masse(j) * mag
        vitesse(j) += (dx, dy, dz) * masse(i) * mag
    pour chaque corps : position += dt * vitesse

energy() :
    e = 0
    pour i de 0 à 4 :
        e += 0.5 * masse(i) * (vx² + vy² + vz²)
        pour j de i+1 à 4 : e -= masse(i) * masse(j) / sqrt(distance²(i, j))

main(n) :
    p = somme des vitesse(i) * masse(i) ; vitesse(Soleil) = -p / SOLAR_MASS
    afficher energy() avec 9 décimales
    répéter n fois : advance(0.01)
    afficher energy() avec 9 décimales
```

Arguments : `n` en premier argument (1000 si absent). Le tableau single utilise la taille de
`bench-sizes.txt` (25 000 000).

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Les corps sont des enregistrements** : `struct` en C, Rust, Zig, Go, C# et Nim, objets d'une
  classe en Tenor, Java et Python. Pas de tableaux séparés par coordonnée.
- **Une racine carrée exacte par paire** (`sqrt` de la bibliothèque standard), dans l'ordre des
  opérations ci-dessus. En Go, les conversions `float64()` empêchent les multiplications-additions
  fusionnées (FMA).
- **Interdit** : les vecteurs SIMD, la racine carrée inverse approchée (`rsqrt`, Newton), le
  précalcul des paires, le déroulage manuel des boucles et les flags de calcul flottant rapide.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`
  (`make check ALGO=nbody`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (NBody.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (NBodySingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |
