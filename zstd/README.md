# Benchmark zstd

Compression et décompression Zstandard par l’implémentation en Tenor de `tenor.util.zstd`, comparées à la
bibliothèque de référence libzstd 1.5.7 appelée depuis C, Rust et Python, et à une implémentation en Java pur.

## Travail mesuré

`src/ZstdBench.tenor` génère deux corpus déterministes de même taille (8 Mio par défaut) :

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
tools/tenorc.sh -o zstd.exe examples/zstd/src && ./zstd.exe 8 10
clang -pipe -Wall -O3 -static examples/zstd/reference/zstd-clang.c -lzstd -o zstd-c.exe && ./zstd-c.exe 8 10
cargo build --release --manifest-path examples/zstd/reference-rust/zstd-rust/Cargo.toml   # puis zstd-rust 8 10
javac -cp aircompressor-0.27.jar -d jz examples/zstd/reference-java/ZstdBench.java
java --sun-misc-unsafe-memory-access=allow -cp "jz;aircompressor-0.27.jar" ZstdBench 8 10
python3 -I examples/zstd/reference-python/zstd_bench.py 8 10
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
* Python : module standard `compression.zstd` de CPython 3.14.8 (MSYS2), liaison de libzstd 1.5.7 ; compresseur
  réutilisé (taille annoncée par `set_pledged_input_size`, somme de contrôle). Le module ne décompresse pas dans un
  tampon existant et un `ZstdDecompressor` ne lit qu’une trame : chaque décompression est un appel de
  `compression.zstd.decompress`, qui crée son contexte et alloue le résultat.

## Mesures

23 octobre 2026, Intel Core i9-12900K, Windows 10, clang/LLVM 23.1.3, Tenor par le générateur LLVM par
défaut (cible `x86-64-v2` ; « native » : `--target-cpu native`), après les optimisations du générateur et
l’adoption de `tenor.util.Bytes` par `tenor.util.zstd` ([llvm-backend.md](../../docs/llvm-backend.md)). Cinq manches
alternant les six programmes, chacune donnant le meilleur de 10 exécutions ; médiane des manches [minimum, maximum],
en Mo/s. Sortie standard identique d’une manche à l’autre pour chaque programme, et identique à celle de Tenor pour C,
Rust et Python. D’autres sessions tournaient sur la machine pendant la série (la série précédente du même jour donnait
3 à 4 % de plus à C comme à Tenor).

| Corpus, niveau | Implémentation | Taux | Compression | Décompression |
| --- | --- | --- | --- | --- |
| text, 1 | Tenor | 2,633 | 256 [249, 257] | 723 [714, 740] |
| text, 1 | Tenor native | 2,633 | 275 [274, 275] | 768 [766, 769] |
| text, 1 | C (libzstd) | 2,636 | 374 [372, 374] | 1364 [1348, 1387] |
| text, 1 | Rust (zstd-sys) | 2,636 | 348 [341, 349] | 1294 [1284, 1306] |
| text, 1 | Java (aircompressor) | — | non disponible ¹ | — |
| text, 1 | Python (compression.zstd) | 2,636 | 353 [340, 355] | 801 [774, 862] |
| text, 3 | Tenor | 2,848 | 187 [182, 188] | 669 [645, 685] |
| text, 3 | Tenor native | 2,848 | 184 [180, 193] | 699 [684, 708] |
| text, 3 | C (libzstd) | 2,851 | 254 [252, 255] | 1244 [1228, 1253] |
| text, 3 | Rust (zstd-sys) | 2,851 | 251 [250, 252] | 1179 [1141, 1198] |
| text, 3 | Java (aircompressor) | 2,833 | 176 [172, 177] | 841 [778, 851] |
| text, 3 | Python (compression.zstd) | 2,851 | 241 [235, 245] | 676 [626, 737] |
| binary, 1 | Tenor | 1,982 | 331 [325, 334] | 737 [716, 739] |
| binary, 1 | Tenor native | 1,982 | 364 [356, 365] | 763 [745, 765] |
| binary, 1 | C (libzstd) | 1,983 | 564 [563, 568] | 1220 [1195, 1221] |
| binary, 1 | Rust (zstd-sys) | 1,983 | 490 [481, 491] | 1065 [1040, 1066] |
| binary, 1 | Java (aircompressor) | — | non disponible ¹ | — |
| binary, 1 | Python (compression.zstd) | 1,983 | 503 [498, 508] | 758 [728, 819] |
| binary, 3 | Tenor | 2,017 | 202 [198, 218] | 810 [797, 828] |
| binary, 3 | Tenor native | 2,017 | 203 [202, 213] | 839 [827, 840] |
| binary, 3 | C (libzstd) | 2,018 | 348 [342, 349] | 1345 [1338, 1347] |
| binary, 3 | Rust (zstd-sys) | 2,018 | 323 [312, 327] | 1133 [1107, 1134] |
| binary, 3 | Java (aircompressor) | 2,015 | 172 [169, 178] | 758 [751, 769] |
| binary, 3 | Python (compression.zstd) | 2,018 | 308 [301, 323] | 720 [701, 831] |

¹ aircompressor ne réalise pas la stratégie des niveaux 1 et 2.

Tenor atteint 58 à 74 % du débit de compression de libzstd (C) et 53 à 60 % de son débit de décompression, avec des
taux de compression égaux à 0,1 % près (mêmes stratégies et paramètres que la référence). Il compresse moins vite que
Python (qui appelle la même libzstd : 66 à 78 % de son débit) et décompresse un peu moins vite que lui (90 et 99 %
sur le texte, 97 % sur le binaire au niveau 1), sauf sur le binaire au niveau 3 (113 % ; Python paie l’allocation de
chaque résultat). Face à Java pur au niveau 3, Tenor compresse plus vite (106 et 117 %) et décompresse moins vite le
texte (80 %) mais plus vite le binaire (107 %). La cible `native` (BMI2, AVX2) donne +7 à +10 % en compression au
niveau 1 et +3 à +6 % en décompression, et reste neutre au niveau 3. Les trames produites par Tenor sont décodées par
libzstd aussi vite que les siennes. Le tableau ci-dessus précède les optimisations suivantes du même jour.

## Écart avec libzstd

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
