# Journal du benchmark

Historique des mesures et des optimisations, sorti de `SPEC.md` : il n'impose aucune règle.
Les renvois (§…, annexe A) visent `SPEC.md`.

## zstd : notes et mesures d'origine
> Les programmes du tableau sont dans `single/` ; leurs règles sont dans la section single du même algorithme. Le Java
> mesuré ci-dessous (aircompressor) a été remplacé par un appel de libzstd via `java.lang.foreign`.

Compression et décompression Zstandard par l’implémentation en Tenor de `tenor.util.zstd`, comparées à la
bibliothèque de référence libzstd 1.5.7 appelée depuis C et Rust, et à une implémentation en Java pur.

### Travail mesuré

`single/tenor/ZstdBench.tenor` génère deux corpus déterministes de même taille (8 Mio par défaut) :

* `text` : mots d’un petit vocabulaire tirés selon une distribution biaisée, nombres, phrases et lignes de
  72 colonnes au plus ;
* `binary` : enregistrements de 32 octets little-endian (compteur, horodatage à petits écarts, marche
  aléatoire, catégories, étiquettes, octets aléatoires une fois sur deux).

Chaque corpus est compressé aux niveaux 1 et 3 en une seule trame (taille du contenu et somme de contrôle
XXH64 comprises), puis décompressé dans un tableau préalloué ; compresseur et décompresseur sont réutilisés.
Chaque aller-retour est vérifié. Le programme affiche sur la sortie standard les sommes FNV-1a des corpus et
les vérifications (sortie identique pour tous les programmes sauf Java, voir plus bas ; `expected.txt` pour `1 1`) et sur la sortie
d’erreur les tailles, les taux et le meilleur débit de N exécutions (Mo = 10^6 octets).

Arguments : taille des corpus en Mio (8 par défaut), nombre d’exécutions chronométrées (10 par défaut).

```sh
tools/tenorc.sh -o zstd.exe examples/algos/zstd/single/tenor && ./zstd.exe 8 10
clang -O3 examples/algos/zstd/single/c/main.c -lzstd -o zstd-c.exe && ./zstd-c.exe 8 10
cargo build --release --manifest-path examples/algos/zstd/single/rust/Cargo.toml   # puis zstd-rust 8 10
javac -cp aircompressor-0.27.jar -d jz examples/algos/zstd/multi/java/ZstdBench.java
java --sun-misc-unsafe-memory-access=allow -cp "jz;aircompressor-0.27.jar" ZstdBench 8 10
```

* C : libzstd 1.5.7 du paquet MSYS2 mingw64 (décodeur Huffman en assembleur et chemins BMI2 choisis à
  l’exécution), `ZSTD_compress2` avec somme de contrôle et `ZSTD_decompressDCtx`.
* Rust : crate `zstd-sys` 2.0.16 (la liaison utilisée par la crate `zstd`), qui compile les sources C de
  libzstd 1.5.7 (MSVC, sans assembleur). Aucune implémentation en Rust pur n’était disponible hors ligne.
* Java : aircompressor 0.27 (`io.airlift:aircompressor`, du dépôt Maven local), implémentation en Java pur (accès
  mémoire par `sun.misc.Unsafe`, sans code natif), Temurin 25.0.4. Elle ne compresse qu’au niveau 3 : son
  compresseur réalise la stratégie « double fast » du niveau 3 mais pas la stratégie « fast » des niveaux 1 et 2
  (`UnsupportedOperationException`) ; le programme écrit « level 1: unsupported » à la place des deux vérifications
  du niveau 1. Compresseur et décompresseur réutilisés, décompression dans un tableau préalloué.

### Mesures

23 octobre 2026, Intel Core i9-12900K, Windows 10, clang/LLVM 23.1.3, Tenor par le générateur LLVM par
défaut (cible `x86-64-v2` ; « native » : `--target-cpu native`), après les optimisations du générateur et
l’adoption de `tenor.util.Bytes` par `tenor.util.zstd` ([llvm-backend.md](../../docs/llvm-backend.md)). Cinq manches
alternant les cinq programmes, chacune donnant le meilleur de 10 exécutions ; médiane des manches [minimum, maximum],
en Mo/s. Sortie standard identique d’une manche à l’autre pour chaque programme, et identique à celle de Tenor pour C
et Rust. D’autres sessions tournaient sur la machine pendant la série (la série précédente du même jour donnait
3 à 4 % de plus à C comme à Tenor).

| Corpus, niveau | Implémentation | Taux | Compression | Décompression |
| --- | --- | --- | --- | --- |
| text, 1 | Tenor | 2,633 | 256 [249, 257] | 723 [714, 740] |
| text, 1 | Tenor native | 2,633 | 275 [274, 275] | 768 [766, 769] |
| text, 1 | C (libzstd) | 2,636 | 374 [372, 374] | 1364 [1348, 1387] |
| text, 1 | Rust (zstd-sys) | 2,636 | 348 [341, 349] | 1294 [1284, 1306] |
| text, 1 | Java (aircompressor) | — | non disponible ¹ | — |
| text, 3 | Tenor | 2,848 | 187 [182, 188] | 669 [645, 685] |
| text, 3 | Tenor native | 2,848 | 184 [180, 193] | 699 [684, 708] |
| text, 3 | C (libzstd) | 2,851 | 254 [252, 255] | 1244 [1228, 1253] |
| text, 3 | Rust (zstd-sys) | 2,851 | 251 [250, 252] | 1179 [1141, 1198] |
| text, 3 | Java (aircompressor) | 2,833 | 176 [172, 177] | 841 [778, 851] |
| binary, 1 | Tenor | 1,982 | 331 [325, 334] | 737 [716, 739] |
| binary, 1 | Tenor native | 1,982 | 364 [356, 365] | 763 [745, 765] |
| binary, 1 | C (libzstd) | 1,983 | 564 [563, 568] | 1220 [1195, 1221] |
| binary, 1 | Rust (zstd-sys) | 1,983 | 490 [481, 491] | 1065 [1040, 1066] |
| binary, 1 | Java (aircompressor) | — | non disponible ¹ | — |
| binary, 3 | Tenor | 2,017 | 202 [198, 218] | 810 [797, 828] |
| binary, 3 | Tenor native | 2,017 | 203 [202, 213] | 839 [827, 840] |
| binary, 3 | C (libzstd) | 2,018 | 348 [342, 349] | 1345 [1338, 1347] |
| binary, 3 | Rust (zstd-sys) | 2,018 | 323 [312, 327] | 1133 [1107, 1134] |
| binary, 3 | Java (aircompressor) | 2,015 | 172 [169, 178] | 758 [751, 769] |

¹ aircompressor ne réalise pas la stratégie des niveaux 1 et 2.

Tenor atteint 58 à 74 % du débit de compression de libzstd (C) et 53 à 60 % de son débit de décompression, avec des
taux de compression égaux à 0,1 % près (mêmes stratégies et paramètres que la référence). Face à Java pur au niveau 3, Tenor compresse plus vite (106 et 117 %) et décompresse moins vite le
texte (80 %) mais plus vite le binaire (107 %). La cible `native` (BMI2, AVX2) donne +7 à +10 % en compression au
niveau 1 et +3 à +6 % en décompression, et reste neutre au niveau 3. Les trames produites par Tenor sont décodées par
libzstd aussi vite que les siennes. Le tableau ci-dessus précède les optimisations suivantes du même jour.

### Écart avec libzstd

Mesures du 23 octobre 2026 au soir, chaque exécution fixée sur le même cœur performance (processeur logique 6 de
l’i9-12900K, priorité haute ; les cœurs efficaces 16 à 23 faussaient les comparaisons), 9 manches alternées, Tenor
après la fusion du décodage et de l’exécution des séquences, `@NoVectorize` sur ses copies, le nombre premier de
hachage pré-décalé et l’écriture conditionnelle du flux des séquences (+3,8 à +11,6 % sur la version précédente) :

| Corpus, niveau | Compression C → Tenor | Tenor / C | Décompression C → Tenor | Tenor / C |
| --- | --- | --- | --- | --- |
| text, 1 | 376 → 276 Mo/s | 73 % | 1367 → 823 Mo/s | 60 % |
| text, 3 | 258 → 206 Mo/s | 80 % | 1246 → 764 Mo/s | 61 % |
| binary, 1 | 569 → 359 Mo/s | 63 % | 1226 → 790 Mo/s | 64 % |
| binary, 3 | 350 → 233 Mo/s | 67 % | 1353 → 864 Mo/s | 64 % |

Le 24 octobre, Tenor compilé pour `x86-64-v3` (BMI2 et AVX2 ; la cible par défaut de `tenorc` depuis le
24 octobre, D-361), après le tableau de séquences unique (un mot par séquence, comme le `seqStore` de
libzstd : compression +0,9 à +2,9 %) et les copies de 16 octets du décodeur en une lecture et une écriture
`vector<16, uint8>` (décompression +0,5 à +2,4 %), puis leur première copie hors de la boucle comme
`ZSTD_execSequence` (décompression +0,9 à +2,4 %, médianes de deux séries de 21 manches), 15 manches sur le cœur
fixé :

| Corpus, niveau | Compression C → Tenor v3 | Tenor / C | Décompression C → Tenor v3 | Tenor / C |
| --- | --- | --- | --- | --- |
| text, 1 | 370 → 296 Mo/s | 80 % | 1345 → 881 Mo/s | 66 % |
| text, 3 | 259 → 224 Mo/s | 86 % | 1231 → 806 Mo/s | 66 % |
| binary, 1 | 568 → 400 Mo/s | 70 % | 1227 → 841 Mo/s | 69 % |
| binary, 3 | 343 → 249 Mo/s | 73 % | 1329 → 918 Mo/s | 69 % |

Le 25 octobre, après la table de hachage unique, la preuve des index décalés (`findFast`) et l’agrandissement de la
sortie sur le chemin lent du décodeur, 11 manches alternées sur le cœur fixé (processeur logique 14) :

| Corpus, niveau | Compression C → Tenor | Tenor / C | Décompression C → Tenor | Tenor / C |
| --- | --- | --- | --- | --- |
| text, 1 | 377 → 304 Mo/s | 81 % | 1362 → 933 Mo/s | 68 % |
| text, 3 | 257 → 225 Mo/s | 87 % | 1236 → 862 Mo/s | 70 % |
| binary, 1 | 562 → 403 Mo/s | 72 % | 1220 → 865 Mo/s | 71 % |
| binary, 3 | 344 → 255 Mo/s | 74 % | 1350 → 951 Mo/s | 70 % |

Sur `x86-64-v2`, les mêmes changements donnent +1,8 à +3,5 % en compression ; en décompression, −1,4 à +1,1 % selon
les séries, sans écart significatif (bruit d’environ 1 à 2 % dû aux autres compilations de la machine).

Temps par phase pour `8 20` (part de chaque fonction dans un profil par échantillonnage, multipliée par le temps total
mesuré sur le cœur fixé : Tenor 3,77 s, C 2,65 s ; les fonctions statiques de libzstd, inlinées, sont comptées avec
la phase qui les appelle) :

| Phase | Tenor | C | Écart |
| --- | --- | --- | --- |
| Recherche « double fast » (niveau 3, `count` compris) | 1,30 s | 1,05 s | +24 % |
| Recherche « fast » (niveau 1) | 0,69 s | 0,55 s | +25 % |
| Codage entropique de la compression (séquences, Huffman, histogrammes) | 0,74 s | 0,49 s | +50 % |
| Décompression (séquences, copies, Huffman, tables) | 0,85 s | 0,42 s | ×2 |

Causes établies sur le code machine des boucles chaudes :

* **Décalages variables sans BMI2** (réglé depuis par le passage de la cible par défaut à `x86-64-v3`). La cible
  `x86-64-v2` n’a pas `shrx`/`shlx`/`bzhi` : tout décalage d’un
  nombre de bits variable passe par `%cl`, ce qui ajoute des déplacements et des sauvegardes de registres dans les
  boucles d’extraction et d’écriture de bits (décodage des séquences, Huffman, flux des séquences). libzstd choisit à
  l’exécution des versions BMI2 du décodeur et son décodeur Huffman est écrit en assembleur x86-64 (4 flux). La cible
  `native` donne +3 à +6 % en décompression et +7 à +10 % en compression de niveau 1.
* **Pression sur les registres.** Les boucles de Tenor manipulent davantage de tableaux distincts (tables FSE,
  codes, bits supplémentaires, tampons de séquences : 9 dans le flux des séquences) que libzstd, qui passe des
  pointeurs dans des structures : tableaux et longueurs sont relus depuis la pile à chaque itération. Les deux tables
  de hachage de la stratégie « double fast » (niveau 3) forment depuis le 25 octobre un seul tableau (table courte à
  `1 << hashLog`) : un pointeur et une longueur de moins dans la boucle de recherche, compression de niveau 3 +1,6 à
  +2,1 % (texte) et +0,4 à +0,7 % (binaire). Le niveau 1 perd 0,5 à 0,7 % alors que le code machine de `findFast`
  est identique octet pour octet : seule son adresse change (`-falign-loops=32` ne corrige pas l’effet). Le
  décodeur des séquences garde plus de seize valeurs vivantes (environ six passages par la pile par séquence) ;
  libzstd y passe aussi par la mémoire (`seq_t`), et son point le plus chaud reste la copie de 16 octets d’une
  correspondance, qui lit la sortie qu’elle vient d’écrire.
* **Tables de décodage** (corrigé depuis) : chaque entrée occupait deux mots de 8 octets (valeur et masques), soit six
  lectures par séquence. Une entrée de 8 octets comme `ZSTD_seqSymbol` (base, bits supplémentaires, bits d’état et
  leur masque, état suivant ; trois lectures) donne +1,4 à +1,8 % en décompression (médianes de deux séries de 21 et
  31 manches, cœur fixé). Les longueurs et le décalage y sont lus sans masque, comme `BIT_lookBits` ; lire aussi les
  états ainsi (sans masque) perdait 0,7 % sur le binaire de niveau 1 (t = −2,9) : la mise à jour des états, qui mène à
  l’entrée suivante, garde un décalage et un masque.
* **Table Huffman à résolution fixe** (corrigé depuis) : indexée par les 11 bits suivants quelle que soit la longueur du
  plus long code, son index est un décalage constant (53) au lieu d’un décalage variable par symbole : décompression
  +0,5 à +0,9 % (médianes de 21 manches).
* **Part de BMI2 mesurée** : la même version compilée pour `x86-64-v3` (BMI2, AVX2) gagne +5,2 à +8,8 % en compression
  et +2,0 à +3,7 % en décompression sur `x86-64-v2` ; C reste devant de 25 à 63 %. Le multiversionnement des boucles
  chaudes n’effacerait donc qu’une partie de l’écart.
* **Spécialisation.** libzstd compile une fonction de recherche par longueur minimale de correspondance (modèles
  de fonctions) ; Tenor n’en a qu’une, paramétrée. Le pré-décalage du nombre premier a retiré l’un des deux décalages
  variables du hachage ; il reste celui du `hashLog`, comme dans libzstd. Borne mesurée de la spécialisation (les
  multiplicateurs fixés en constantes) : +0,4 % sur un cas, −0,4 à +0,2 % ailleurs ; un multiplicateur de 64 bits
  occupe de toute façon un registre sur x86-64. Non retenue.
* **Points de sûreté.** Les boucles de recherche, qui appellent `count`, testent une demande de point de sûreté à
  chaque itération ; libzstd n’en a pas.

Contrôles d’indices des tables de hachage prouvés sans masque (25 octobre) : l’analyse des plages de `LRange`
reconnaît `x >> (64 - k)` sous un test `t.length >= (1 << k)` et garde les faits des indices reportés d’une itération
à l’autre (`hash0 = hash1`) ; `findFast` passe de 9 à 4 sites de contrôle, compression de niveau 1 +0,8 à +1,5 %
(deux séries de 21 manches, cœur fixé). Le même test placé dans `findDoubleFast` y retire 4 contrôles mais ralentit
le niveau 3 de 5 à 8 % : n’importe quelle condition ajoutée avant sa boucle (bornes des logarithmes seules, ou
longueurs seules) suffit à déplacer l’allocation des registres de LLVM (davantage de passages par la pile, une chaîne
de copies entre registres à chaque itération) ; non retenu. Hypothèses écartées par mesure : les contrôles d’indices
des tables de hachage masqués par `& (length - 1)` (prouvés : aucun gain) et des tables de symboles FSE (gain de 0,2 à 0,8 % mais décompression −0,8 % par effet de
placement), le coût des appels à `count` et `copyLiterals` (inlining forcé : −2,3 à +1,1 %), un test de plage unique
avant les copies de 16 octets ou la sortie de leur première copie hors de la boucle (décompression −2 à −6 %). Essais
du même soir, non retenus : appels aux intrinsèques et aux naturels purs comptés comme des feuilles pour les sondes de
pile (compression +0,3 %, décompression −0,6 à −1,3 %), test de plage unique des copies de 16 octets sous
`@NoVectorize` (neutre à −0,5 %). Le 24 octobre, non retenus : les six tables de l’encodeur des séquences réunies en deux tableaux
(paramètres passés sur la pile ; neutre), et les opérations vectorielles comptées comme sans point de sûreté dans
`LPoll` (les copies deviennent des boucles quiescentes, dont l’entrée et la sortie coûtent plus qu’un poll pour une
ou deux itérations : décompression −1,4 à −2,3 %). Le 24 octobre, non retenus non plus : le rechargement conditionnel du
milieu de séquence de `ZSTD_decodeSequence` (binaire de niveau 1 +1,1 %, texte de niveau 1 −0,3 à −0,4 %), et la
comparaison exacte signé/non signé émise en ligne au lieu de `tn_ir_cmp_su` (déjà inlinée depuis l’unité de support :
compression binaire de niveau 3 −1,1 à −1,9 %). Le 25 octobre, non retenus : la borne inférieure d’une longueur (`dt.length >= 2048`) utilisée dans la
preuve des accès (décodeur Huffman à quatre flux : 20 contrôles à 0, temps inchangés, |t| < 1,1), `-O3` au lieu de
`-O2` pour le code généré (décompression du texte −1,2 à −1,7 %), et les copies du décodeur par 32 octets par
itération comme `ZSTD_wildcopy` (décompression −2,7 à −4,7 % : la plupart des copies sont courtes). Retenu le même jour : dans
`decodeExecute`, l’agrandissement de la sortie passe sur le chemin lent (le chemin rapide implique déjà la place,
`fastEnd <= o.length - 32`) ; le chemin chaud perd un test et un appel possible : décompression +1,3 à +2,7 % (trois
séries de 15 à 21 manches). Non retenus : ne pas mettre à jour les états après la dernière séquence comme
`ZSTD_decodeSequence` (texte −0,4 à −0,8 %), sortir de la boucle de `findDoubleFast` la mesure et l’écriture des
correspondances (dans le bruit). La fragilité de l’allocation des registres reste forte : retirer du décodeur une
variable locale inutilisée (`litLast`) y coûtait 3 %, sans autre changement du code source. Essais suivants, non retenus : PGO
(`--profile-generate` / `--profile-use`, même entraîné sur la charge mesurée : compression de niveau 3 −7 à −13 %),
décodeur Huffman à deux symboles par lecture comme `HUF_decompress4X2` (binaire −6 %), boucles de copie vectorielles
en strip-mining (un poll toutes les 1024 itérations : décompression −7 à −14 %, le compteur coûte plus qu’un poll pour
une ou deux itérations). Les polls pèsent pourtant : sans aucun poll (exécutable d’essai, non livrable), la
décompression gagne 5,5 à 13,8 % ; marquer le chemin lent `cold` ou restreindre ses effets mémoire ne change rien,
le coût est le poll lui-même dans des boucles de quelques instructions. Retenu ensuite (D-365) : les boucles dont
l’analyse des plages prouve au plus 1024 itérations, de corps sans point de sûreté (opérations vectorielles comprises),
n’ont plus de poll — la latence garantie est celle d’une boucle strip-minée — et le chemin rapide du décodeur se limite
aux longueurs de 8192 octets (au-delà, `System.arraycopy`) : décompression +5,7 % (text1), +6,8 % (text3), +2,0 %
(binary1), +0,8 % (binary3, dans le bruit), compression inchangée ; suite Benchmarks Game neutre (k-nucléotide et
revcomp : IR identiques, bruit).

## Journal du tableau opt

Features gardées par algorithme et par langage, et portages essayés d'un langage à l'autre avec
leurs mesures. Ce journal n'ajoute aucune règle (voir §5.4).

> Les lignes qui disent « le programme multi » ou « le programme single » décrivent des
> programmes opt qui reprennent un autre tableau. Selon la règle « jamais plus lent » du §5.4, ils
> ne sont pas conformes (sauf pidigits) et leur optimisation est à retravailler.

### Ce que chaque benchmark exploite

« Pris un par un » : chaque thread prend la tâche suivante à un compteur atomique (ou le pool la lui
donne), si bien que les threads libres prennent le reste quand une tâche est longue.

| Benchmark | Features utilisées |
|---|---|
| binarytrees | arbres d'une même profondeur groupés en blocs pris un par un ; une région par arbre en Tenor, un `FixedBufferAllocator` par thread vidé après chaque arbre en Zig (l'`ArenaAllocator`, protégé par des atomiques, est environ 4 fois plus lent), un `obstack` par thread en C ; allocateur par défaut ailleurs, avec `{.acyclic.}` sur le nœud en Nim (ORC ne cherche pas de cycle dans un arbre, -10 %) ; C# : le programme multi (ses blocs sur `Parallel.For` : 3,40 s contre 2,76 s, les workers et le ramasse-miettes de .NET se partagent les mêmes cœurs) |
| fannkuchredux | `16 × BENCH_CPU` blocs de permutations pris un par un ; Tenor et Zig : le programme multi (les blocs dynamiques : 1,71 s contre 1,66 s en Tenor, 1,89 s contre 1,85 s en Zig) |
| fasta | C, Java, C# et Tenor : la mise en forme du multi sur un pool, avec en Tenor l'alphabet en tableau de `struct Symbol` créé `new<aos>` (-4 % face à deux tableaux séparés ; `new<soa>` : +9 %), de même en C avec `struct Symbol` (-3,8 %, mais +8 % en Go et rien de net en C#, où il n'a pas été gardé) ; en C#, `RandomNext()` est inliné sur demande (`AggressiveInlining`, -3 %) ; Go, Zig, Rust et Nim : le programme multi. Une table indexée par l'état du générateur (139 968 entrées) remplacerait la recherche linéaire : elle change le travail, interdite pour tous (voir le critère) |
| knucleotide | la table de la section single de son algorithme (annexe A) dans tous les langages. « Blocs » : les positions de chacune des 7 tâches (2 tables de fréquences, 5 motifs) coupées en `BENCH_CPU` blocs comptés chacun dans sa propre table, tous pris un par un dans une même file, les plus grands k d'abord ; puis les 7 tâches prises une par une, la plus grosse d'abord, chacune additionnant ses tables de blocs en une table complète et écrivant dans son propre tampon, affiché dans l'ordre : C, Rust, Zig, Go, Java et C# (mesure approchée à `BENCH_CPU=8`, 15 exécutions alternées, sans hyperfine : C 0,151 s contre 0,160 s pour le multi, Rust 0,257 contre 0,314, Zig 0,256 contre 0,320, Go 0,364 contre 0,391, Java 0,735 contre 0,768, ces deux derniers dans le bruit ; C# non mesuré, pas de toolchain). « Une tâche par k » (chaque tâche comptant sa table entière) essayé en C : 0,204 s, plus lent que le multi, la table k = 18 comptée sur un seul thread. Nim : le programme multi (non mesuré, pas de toolchain) |
| mandelbrot | `64 × BENCH_CPU` blocs de lignes pris un par un |
| revcomp | les blocs de lignes du multi sur un pool en C (OpenMP) ; ailleurs le programme multi : trois séquences et un temps dominé par les entrées-sorties, un pool n'y gagne rien (mesuré en C# : 1,17 s contre 1,14 s ; en Java : 2,16 s contre 2,14 s) |
| spectralnorm | les produits matrice-vecteur sur un pool en C (OpenMP), Java et C# ; Tenor : le programme multi (son pool : 1,21 s contre 1,17 s) ; en C#, `A(i, j)` est inliné sur demande (`AggressiveInlining`, -12 %) ; Rust, Go, Zig et Nim : le programme multi (pool persistant non codé, voir plus bas) |
| bignums | les `4 × r` calculs (4 par répétition, répétitions indépendantes) pris un par un sur les threads standard (goroutines en Go), chacun avec ses propres entiers ; les lignes de la dernière répétition sont affichées ; l'arithmétique multiprécision reste celle du single |
| jsonparse | les 10 analyses-parcours (analyseur écrit à la main) prises une par une, au plus `BENCH_CPU` threads ; chaque analyse construit son propre arbre, nœud par nœud avec l'allocation par défaut (plus d'arène en Zig) ; les totaux de la dernière sont affichés |
| jsonserialize | les 10 constructions-écritures (arbre, sérialiseur et CRC-32 écrits à la main, la section single de son algorithme (annexe A)) prises une par une, au plus 10 threads ; le texte du dernier round est gardé ; le générateur du document devient propre à chaque thread en C (`_Thread_local`) et C# (`[ThreadStatic]`), un objet par document en Java (déjà local en Rust, Zig, Go et Nim) ; nœuds alloués un par un par l'allocateur par défaut partout, sans arène (Zig compris) |
| nbody | disposition mémoire : `struct Body` dans le tableau en Tenor (-5 % ; `new<aos>` et `new<stack>` identiques, `new<soa>` 2,3 fois plus lent), structure de tableaux de `double` en Java (-9 %) ; C, Rust, Zig, Go, C# et Nim ont déjà des types valeur, et la structure de tableaux y a été essayée sans gain (Go et C# : dans le bruit ; Nim +5 %, C +28 %, Rust +73 %, Zig 2,1 fois plus lent : un struct laisse le compilateur traiter vx, vy, vz ensemble) |
| pidigits | aucune : calcul séquentiel sur les entiers multiprécision écrits à la main, programme identique au single |
| threadring, virtualthreads | pas de tableau optimisé : ce sont déjà des benchmarks de concurrence |

### Portages d'un langage à l'autre

Chaque optimisation gardée dans un langage a été essayée dans les autres langages qui ont la même
feature. Protocole : même sortie à l'octet près, hyperfine avec `BENCH_CPU=3` sur les cœurs 1 à 3
à la taille du tableau optimisé, et une seconde mesure à l'ordre inversé quand l'écart est proche
du bruit. Un changement n'est gardé que s'il gagne.

Gardés :

| Portage | D'où | Vers | Gain |
|---|---|---|---|
| alphabet de fasta en tableau de `struct Symbol` | Tenor | C | -3,8 % (2,99 → 2,88 s) |
| `AggressiveInlining` sur `RandomNext()` de fasta | C# spectralnorm | C# fasta | -3 % (deux mesures, deux ordres) |
| une région ou arène par tâche | Tenor, Zig, C binarytrees | Nim binarytrees, par `{.acyclic.}` | -10,2 % (4,21 → 3,78 s) |

Essayés puis retirés :

| Portage | Vers | Résultat |
|---|---|---|
| alphabet de fasta en tableau de structs | Go, C# | Go +8,3 % ; C# -1,7 %, dans le bruit |
| `AggressiveInlining` sur `Code(byte)` de knucleotide | C# | -0,4 % : le JIT l'inlinait déjà |
| structure de tableaux de nbody (Java, -9 %) | C, Rust, Zig, Go, C#, Nim | Go -0,7 % et C# +0,5 % (bruit) ; Nim +5 %, C +28 %, Rust +73 %, Zig 2,1 fois plus lent : un struct laisse le compilateur traiter vx, vy, vz ensemble |
| `sync.Pool` pour les nœuds, à défaut d'arène | Go binarytrees | +64 % (9,98 → 16,3 s) : chaque `Get` et `Put` coûte plus qu'une allocation du runtime, et le ramasse-miettes vide le pool à chaque cycle |
| `restrict` sur les boucles qui écrivent des `char` | C fasta, revcomp | +1,0 % et -0,5 % |
| threads virtuels (un par tâche) au lieu du pool fixe | Java, 12 programmes | de -4,8 % à +4,1 %, rien qui tienne à l'ordre inversé (au mieux -1,4 %) |
| `VirtualThread.spawn` et `TaskScope` au lieu de `Thread` et `ThreadPool` | Tenor, 12 programmes | aucun gain (zstd -2,4 %, puis -1,3 % à l'ordre inversé) ; fasta +16 %, knucleotide +30 %, revcomp +13 % |

Les threads légers ne gagnent rien ici : ces programmes ont autant de tâches de calcul que de
cœurs, alors qu'un thread léger sert quand des milliers de tâches attendent des entrées-sorties.

Non portés, avec la raison :

- **Le pool persistant** (des threads créés une fois et réutilisés, au lieu de threads créés
  puis détruits à chaque produit ou séquence) en spectralnorm (Rust, Zig, Nim, Go) et en revcomp
  (Rust, Zig, Nim, Go, Tenor) : environ 120 créations de thread pour une seconde de calcul en
  spectralnorm, 9 en revcomp ; gain attendu sous 1 %, non codé par décision.
- **L'arène réutilisée en Zig bignums** : les grands entiers sont réécrits en place et
  réalloués seulement quand ils grandissent ; gain attendu sous 1 %.
- **Les arènes** en Rust, Go, Java et C# : aucune dans la bibliothèque standard. Java et
  C# en ont l'équivalent automatique : la jeune génération de leur ramasse-miettes alloue par
  incrément d'un pointeur dans une zone réutilisée.
- **Les régions de Tenor hors de binarytrees** : une région ne reçoit que les objets créés par
  `new<region(r)>`, pas ceux du parseur JSON de la bibliothèque standard.
- **`{.acyclic.}` ailleurs en Nim** : les autres types `ref` de ses programmes viennent de la
  bibliothèque standard (`JsonNode`).
- **L'inlining forcé en C, Rust, Zig et Nim** : les binaires n'ont plus de symbole pour
  `A(i, j)` de spectralnorm, le compilateur l'a déjà inliné.
- **`@Align(CacheLine)` de Tenor contre le faux partage**, ou un bourrage équivalent ailleurs :
  les résultats par thread ne sont écrits qu'une fois par bloc.
- **La monomorphisation** : Rust, Zig, C#, Nim et Tenor ne boxent déjà pas ; la table de
  knucleotide imposée par la section single de son algorithme (annexe A) range déjà clés et
  comptes dans des tableaux primitifs, sans boxing, y compris en Java.
- **`new<soa>` de Tenor** : plus lent partout où il a été essayé (nbody 2,3 fois, fasta +9 %), à
  cause d'un bug du compilateur. Dès qu'un programme crée un tableau `new<soa>` d'un struct,
  chaque accès `t[i].f` teste à l'exécution la disposition du tableau, et LLVM ne sort ce test
  que des boucles simples. À reprendre quand le compilateur sera corrigé.

Tenor n'offre ni contrôle de l'inlining ni annotation d'aliasing.

Seule différence de style restante, sans effet mesurable : Rust mandelbrot distribue ses 192
blocs de lignes par un itérateur protégé par un `Mutex`, les autres langages par un compteur
atomique.

### Programmes Rust réécrits selon SPEC.md (2026-12-17)

Les programmes d'avant SPEC.md, toutes langues, sont dans `algos-old/` : ce sont eux que décrivent
les lignes ci-dessus. Rust, programme de référence de chaque tableau, a été réécrit le premier.
Mesure indicative, à refaire sur la machine du banc selon le §9.1 : Mac arm64 (8 cœurs
performance), `BENCH_CPU=8` sans épinglage, hyperfine avec 2 manches de chauffe et 10 mesurées,
rapport des médianes et son intervalle à 95 % par bootstrap.

| Algorithme | Features de l'opt Rust | Contre | Opt / meilleur |
|---|---|---|---|
| bignums | les quatre calculs d'un tour pris un par un, au plus min(`BENCH_CPU`, 4) threads ; les tours l'un après l'autre | single | 0,900 [0,896 ; 0,903] |
| binarytrees | blocs d'arbres pris un par un, les plus profonds d'abord, arbres d'étirement et de longue durée compris | multi | 0,588 [0,568 ; 0,619] |
| fannkuchredux | `256 × BENCH_CPU` blocs de permutations pris un par un | multi | 0,958 [0,947 ; 0,971] |
| fasta | en chaîne : tirage du bloc k+1, recherche du bloc k par lots de 256 lignes pris un par un, écriture du bloc k-1 | multi | 0,805 [0,763 ; 0,813] |
| jsonparse | parcours de l'arbre en `BENCH_CPU` blocs contigus ; l'analyse reste séquentielle | single | 0,976 [0,969 ; 0,982] |
| jsonserialize | tirages dans l'ordre sur le thread principal ; construction, écriture et libération en blocs parallèles ; CRC à la fin | single | 0,270 [0,263 ; 0,276] |
| knucleotide | `7 × BENCH_CPU` blocs pris un par un, les plus grands k d'abord, fusion par le thread du dernier bloc ; comptage générique sur `const K` | multi | 0,772 [0,756 ; 0,787] |
| mandelbrot | `64 × BENCH_CPU` blocs de lignes pris un par un | multi | 0,698 [0,665 ; 0,720] |
| revcomp | lecture et traitement en recouvrement : une séquence complète est remplie et écrite pendant que la suivante est compactée | multi | 0,962 [0,928 ; 0,984] |
| spectralnorm | threads créés une fois, une `Barrier` entre les 40 produits, les blocs du multi | multi | 0,987 [0,971 ; 1,009] |
| nbody | aucune : le programme single | single | 1,016 [0,998 ; 1,045] |
| pidigits | aucune : le programme single | single | 0,988 [0,974 ; 0,995] |

- **nbody et pidigits** sont des copies du single, le cas que prévoit le §5.4. nbody : chaque pas
  dépend du précédent et n'a que 10 paires ; la structure de tableaux a déjà coûté +73 % en Rust
  (plus haut). L'ordre des champs et `#[repr(align)]` n'ont pas été essayés. pidigits : le seul
  travail indépendant d'un pas, les divisions de d3 et d4, dure quelques microsecondes.
- **spectralnorm** gagnait 2,7 % à la première mesure (0,973 [0,935 ; 1,002]). Remesuré en deux
  séries de 10 manches, multi puis opt (0,980), puis opt puis multi (0,989) : les deux réunies
  donnent 0,987 [0,971 ; 1,009], et l'intervalle touche 1. Une manche ne dure ici que 136 ms à la
  taille 5500, ce qui élargit l'intervalle. Sous le seuil du §5.4 : à trancher sur la machine du
  banc ; s'il n'y gagne pas 3 %, l'opt redevient une copie du multi.
- **jsonparse** gagnait 3,5 % (0,965 [0,937 ; 0,976]) avant les contrôles d'erreur d'A.5
  (dépassement de l'int64, demi-paire de substitution isolée), ajoutés au single comme à l'opt.
  Remesuré ensuite en deux séries de 10 manches, single puis opt (0,985), puis opt puis single
  (0,968) : le programme passé en second perd environ 1 %. Les deux séries réunies donnent
  0,976 [0,969 ; 0,982], sous le seuil du §5.4. À trancher sur la machine du banc, comme
  spectralnorm : s'il n'y gagne pas 3 %, l'opt redevient une copie du single.
- mandelbrot et fasta partagent leurs blocs par un itérateur protégé par un `Mutex`, pas par un
  compteur atomique : Rust sûr ne donne pas de `&mut` disjoints depuis un indice atomique.

### Décisions du 2026-12-18 (SPEC.md)

- **zstd, Nim absent** (§6.2, §6.4, A.16) : le paquet `zstd` 0.9.0 compresse par
  `ZSTD_compressCCtx`, qui ignore tout paramètre sauf le niveau, et ne peut donc pas activer la
  somme de contrôle qu'exige A.16. Le programme la réglait par deux `importc` déclarés par lui
  (`ZSTD_CCtx_setParameter`, `ZSTD_compress2`) : une liaison écrite pour le benchmark, que le §6.2
  refuse. Programme `algos/zstd/eco-single/nim` retiré, jamais compilé ni mesuré.
- **spectralnorm opt, Nim : copie du multi.** Le seul gain de la famille 1 ouvert à cet opt, des
  threads créés une fois et une barrière entre les 40 produits (le gain cherché en Rust, voir plus
  haut), demande une barrière de la bibliothèque standard ; celle de Nim n'en a pas, et une
  barrière faite d'un `Lock` et d'une `Cond` de `std/locks` est écrite à la main. L'inlining de
  `A(i, j)` (famille 4) n'apporte rien : le compilateur l'inline déjà (plus haut). Aucune mesure :
  Nim n'a pas encore été compilé sur la machine du banc.
- **spectralnorm opt, C** : la barrière faite main (mutex, variable de condition, compteur de
  phase), écrite parce que macOS n'a pas `pthread_barrier_t`, est remplacée par `pthread_barrier_t`
  de POSIX. Seule la machine du banc, sous Linux, compte. Sortie identique au multi à la taille
  1000 avec `BENCH_CPU` = 1, 3 et 8 ; pas encore chronométré.
- **binarytrees opt, C** : le repli sur `malloc` pour les systèmes sans `obstack` (macOS) est
  retiré. La première zone de l'obstack, dimensionnée pour un arbre d'étirement et vidée après
  chaque arbre, est une arène réutilisée, que la famille 7 du §5.4 permet. Sortie identique au
  single à la profondeur 12 avec `BENCH_CPU` = 1 et 4.
- **virtualthreads, Nim** (A.15) : le verrou imposé, un `Future[void]` commun, coûte O(n²) en Nim
  2.4. Le temps de Nim n'est pas publié, sa mémoire par tâche l'est.
- **virtualthreads, Tenor** (A.15) : verrou `CompletableFuture` (complété une fois, attendu par
  `get`), `join` de chaque thread. `tenor.util.concurrent` n'a ni `CountDownLatch` ni barrière
  (vérifié avec `tenorc` 2026.12.27).
- **Boucles d'événements C** (A.14, A.15) : appels fixés tels que les programmes les utilisent ;
  libuv utilise `uv_idle_t` en threadring et `uv_async_t` en virtualthreads, raison écrite dans
  A.14.

### Programmes Tenor du 2026-12-18

Les 44 programmes Tenor manquants sont écrits selon SPEC.md (annexe A), avec le Java du même
tableau pour modèle. Tous compilent (`tenorc` 2026.12.27, LLVM, `-O3`, x86-64) et passent
`make check`, y compris à la taille du banc ; ceux qui lisent `BENCH_CPU` ont été vérifiés avec
1, 3 et 8. Aucun n'est encore chronométré : les choix d'opt ci-dessous restent à confirmer sur la
machine du banc (seuil de 3 % du §5.4).

- **Opt, famille 1** (threads standard `Thread`, compteur `AtomicInt64`), comme les opt Java :
  knucleotide (`7 × BENCH_CPU` blocs pris un par un, les plus grands k d'abord, fusion par le
  thread du dernier bloc), bignums (les quatre calculs d'un tour, au plus min(`BENCH_CPU`, 4)
  threads), jsonparse (parcours d'un tableau d'au moins 256 éléments en `BENCH_CPU` blocs ;
  analyse séquentielle), jsonserialize (tirages gardés par le thread principal, construction et
  écriture en `BENCH_CPU` blocs). Mêmes répartitions qu'en Java, mais un `Thread` créé par bloc au
  lieu d'un pool.
- **Opt, copies** : pidigits Tenor est une copie du single (calcul séquentiel, comme en Rust) ;
  spectralnorm Tenor est une copie du multi (pas de barrière dans `tenor.util.concurrent` ; le pool
  était plus lent : 1,21 s contre 1,17 s, plus haut).
- **zstd, Tenor** : `tenor.util.zstd` écrit par défaut la somme de contrôle et la taille du contenu
  (descripteur de trame 0xA4, vérifié aux niveaux 1 et 3) ; il n'a ni réglage de la somme de
  contrôle ni appel qui donne sa version : la sortie d'erreur nomme la bibliothèque standard, dont
  la version est celle de la chaîne Tenor archivée avec les résultats.
- **bignums eco-single, Tenor** : `BigInteger.divide` n'accepte qu'un `BigInteger` ; les divisions
  par un petit entier passent par `BigInteger.fromExact(k)`, ce qu'A.1 permet.
- **Pièges du langage rencontrés** : `mask` est un mot réservé ; un `char` ne se compare qu'à un
  `char` (l'analyseur de jsonparse compare les octets à leurs codes ASCII).
