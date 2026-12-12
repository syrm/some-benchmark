# mandelbrot : algorithme du tableau single

Tous les programmes du tableau single de mandelbrot suivent **exactement** l'algorithme naïf
ci-dessous. Le tableau compare donc les langages et leurs compilateurs, pas des astuces
d'implémentation. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (`c-single`).

## Algorithme

```
n = taille de l'image ; octets par ligne = (n + 7) / 8 ; inv = 2.0 / n
écrire "P4\n{n} {n}\n"
pour y de 0 à n-1 :
    ci = y * inv - 1.0
    ligne = octets à 0
    pour x de 0 à n-1 :
        cr = x * inv - 1.5
        zr = zi = tr = ti = 0.0 ; i = 0
        tant que i < 50 et tr + ti <= 4.0 :
            zi = 2.0 * zr * zi + ci
            zr = tr - ti + cr
            tr = zr * zr
            ti = zi * zi
            i = i + 1
        si tr + ti <= 4.0 : mettre à 1 le bit 7 - (x mod 8) de ligne[x / 8]   -- pixel le plus à gauche = bit de poids fort
    écrire la ligne
```

Arguments : `n` en premier argument (200 si absent). Le tableau single utilise la taille de
`bench-sizes.txt` (4000). `n` n'a pas besoin d'être un multiple de 8 : les bits restants du
dernier octet d'une ligne valent 0.

## Règles

- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Chaque pixel est calculé seul, en flottant 64 bits scalaire, avec le test d'échappement après
  chaque itération.** Les coordonnées sont `x * inv - 1.5` et `y * inv - 1.0`, et pas
  `2x/n - 1.5` : l'arrondi n'est pas le même.
- **Calcul flottant IEEE strict**, sans FMA (sinon la sortie change : `-ffp-contract=off` en C)
  et sans fast-math.
- **La sortie passe par l'écrivain tamponné standard du langage, avec sa taille par défaut, et
  une écriture par ligne** : `stdout` de la libc en C, `BufWriter` en Rust, `System.out` en
  Tenor. Zig utilise le tampon de 64 KiB de son bloc de compatibilité Zig 0.17.
- **Interdit** : les vecteurs explicites (SIMD, `@Vector`, `vector<…>`, intrinsics), le calcul
  de 8 pixels ensemble, le test d'échappement espacé (toutes les 4 ou 8 itérations), le saut du
  test quand l'octet précédent était non nul, les tables de coordonnées précalculées et l'image
  entière gardée en mémoire avant l'écriture.
- La sortie doit être identique octet par octet à `expected.bin` et à celle de `c-single`
  (`make check ALGO=mandelbrot`).

Comment vérifier : le binaire ne contient ni `vfmadd`/`vfmsub`/`vfnmadd`, ni `vmulpd`/`vaddpd`
dans la boucle de calcul.

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (Mandelbrot.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (MandelbrotSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |

## Pourquoi pas les astuces

Les programmes rapides (C #9, Rust #4, Zig 1, `src/` Tenor) calculent 8 pixels à la fois dans des
registres vectoriels. Ils ne testent l'échappement que toutes les quelques itérations, et sautent
ce test quand l'octet précédent contenait déjà un pixel de l'ensemble. Ils mesurent ces astuces et
la largeur SIMD du CPU, pas les langages. Les variantes multithread restent dans le tableau
multithread.
