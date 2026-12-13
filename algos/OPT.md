# Tableau optimisé (`ALGO/opt/LANG/`, label `LANG-opt`)

Le tableau optimisé mesure le **même algorithme naïf** que le tableau single
(`ALGO/single/README.md`), avec la même sortie octet par octet, mais il permet en plus à chaque
langage d'utiliser sept familles de features qu'il fournit lui-même. Il a son propre classement.
Les tableaux single et multi gardent leurs règles et ne sont pas touchés.

La question posée n'est plus « à travail et code égaux, quel compilateur et quel runtime vont
le plus vite ? » mais « que donne chaque langage quand on utilise ce qu'il fournit pour cet
algorithme ? » (la position du Benchmarks Game, limitée à ces sept familles).

## Autorisé en plus des règles du single

1. **Régions et arènes fournies par le langage ou sa bibliothèque standard** : `region` et
   `new<region(r)>` en Tenor, les allocateurs de `std.heap` en Zig (`ArenaAllocator`,
   `FixedBufferAllocator`), les `obstack` de la glibc en C. Une arène peut être vidée et
   réutilisée (une par tâche, par arbre…). Pas d'allocateur écrit à la main : les langages sans
   arène standard (Rust, Go, Java, C#, Nim, Python) gardent leur gestion de la mémoire par
   défaut ; `typed_arena`, `bumpalo` (tiers) et `GOEXPERIMENT=arenas` (expérimental) sont exclus.
   Les annotations de type qui allègent la gestion mémoire standard sont permises (`{.acyclic.}`
   en Nim), comme les recycleurs d'objets de la bibliothèque standard (`sync.Pool` en Go).
2. **Le parallélisme standard** : threads, pools et APIs parallèles de la bibliothèque standard
   (`Thread`, `ThreadPool` et `AtomicInt64` de Tenor, `std.Thread` et `std.atomic` en Zig 0.17,
   qui n'a plus de pool, goroutines, `Parallel.For` et `Task` en C#, `ExecutorService` et
   streams parallèles en Java, `std/typedthreads` en Nim, `multiprocessing` et
   `concurrent.futures` en Python), OpenMP en C (fourni par le compilateur),
   `std::thread::scope` et les atomiques en Rust. Le découpage peut être dynamique et différent
   du multi. Les programmes lisent `BENCH_CPU` (sinon le nombre de processeurs) et ne lancent pas
   plus de threads de calcul que cette valeur. Le parallélisme peut porter sur toute partie
   indépendante du travail (les répétitions d'un benchmark, des calculs sans dépendance), pas
   seulement sur celles qu'exploite le multi. Les threads légers standard (goroutines, threads
   virtuels de Java, `VirtualThread` et `TaskScope` de Tenor) en font partie.
3. **Le calcul à la compilation de tables d'aide et de constantes** : `comptime` en Zig, `const`
   et `const fn` en Rust, `const`/`static` en Nim, `constexpr` en C++… Il ne doit calculer
   **aucune partie de la sortie** : tables de recherche, tables cumulées, constantes dérivées
   seulement. Seulement par l'évaluation du compilateur du langage : la génération de code par un
   programme à part (générateurs de source de C#, `go generate`, script qui écrit un fichier
   source) est exclue. Ici, seuls Zig, Rust et Nim en ont l'usage.
4. **La disposition mémoire** : types valeur (`struct` en C# et en Tenor, `object` plutôt que
   `ref object` en Nim), tableaux de structures (AoS) ou structures de tableaux (SoA, y compris
   `new<aos>` / `new<soa>` de Tenor), compacité des structures (`__slots__` en Python,
   `new<bitpacked>` de Tenor, ordre et taille des champs, `@Align`).
5. **Le contrôle de l'inlining** : forcer ou interdire (`inline`, `__attribute__((always_inline))`
   / `noinline` en C, `#[inline(always)]` / `#[inline(never)]` en Rust, `inline fn` et
   `@call(.always_inline, …)` en Zig, `{.inline.}` en Nim,
   `[MethodImpl(MethodImplOptions.AggressiveInlining)]` en C#, `//go:noinline` en Go).
6. **Les informations d'aliasing** : `restrict` en C, `noalias` en Zig, `{.noalias.}` en Nim,
   `&mut` en Rust.
7. **La monomorphisation des génériques plutôt que le boxing** : génériques spécialisés par type
   (Rust, Zig, C#, Nim ; génériques réifiés de Tenor) ou code écrit pour le type primitif, au
   lieu de collections d'objets boxés. Les collections restent celles de la bibliothèque
   standard : une table de hachage écrite à la main reste interdite.

Toutes ces features gardent l'algorithme naïf et la sortie à l'octet près : une nouvelle
disposition ne change ni l'ordre des calculs en virgule flottante ni le nombre d'opérations.

## Jamais plus lent que le single ou le multi

Le tableau optimisé tourne sur la même entrée que le multi (la taille du multi dans
`bench-sizes.txt`, celle du single quand l'algorithme n'a pas de multi ; `make calibrate` ne
calibre pas ce tableau). Un programme optimisé n'est **jamais plus lent que le meilleur des
programmes single et multi de son langage** sur cette entrée : quand sa feature perd à la mesure
(hyperfine, même machine, seconde mesure à l'ordre inversé si l'écart est proche du bruit), il
reprend le meilleur de ces deux programmes, et son en-tête le dit.

## Toujours interdit

- Changer l'algorithme ou sauter du travail : chaque répétition, chaque arbre, chaque tirage
  du générateur est fait, et la sortie est identique à `expected.txt` pour toute valeur de
  `BENCH_CPU` (`make check ALGO=…`).
- Un allocateur, un pool d'objets, une arène (y compris des nœuds rangés dans un tableau et
  désignés par des indices), une table de hachage, une fonction de hachage (pour remplacer celle
  de la bibliothèque standard, comme SipHash en Rust) ou un ordonnanceur écrits à la main ; une
  bibliothèque tierce qui n'est pas déjà admise dans le single (marquée †) ; `rayon`,
  `crossbeam`, TBB…
- Le SIMD écrit à la main (intrinsics, `@Vector`, `std::simd`, `Vector<T>`, Vector API,
  `vector<N, T>` de Tenor) : la vectorisation automatique du compilateur reste permise.
- Le réglage du ramasse-miettes ou du runtime (`GOGC`, options `-XX`, Server GC, `--gc=none`
  de Tenor, `GOEXPERIMENT`, nombre de porteurs des threads virtuels…) et des options de
  compilation différentes de celles de `bench.sh` (`--mm:arc` en Nim compris).
- La génération de code hors du compilateur du langage (voir la famille 3).

## Ce que chaque benchmark exploite

« Pris un par un » : chaque thread prend la tâche suivante à un compteur atomique (ou le pool la
lui donne), si bien que les threads libres prennent le reste quand une tâche est longue.

| Benchmark | Features utilisées |
|---|---|
| binarytrees | arbres d'une même profondeur groupés en blocs pris un par un ; une région par arbre en Tenor, un `FixedBufferAllocator` par thread vidé après chaque arbre en Zig (l'`ArenaAllocator`, protégé par des atomiques, est environ 4 fois plus lent), un `obstack` par thread en C ; allocateur par défaut ailleurs, avec `__slots__` en Python (-13 %) et `{.acyclic.}` sur le nœud en Nim (ORC ne cherche pas de cycle dans un arbre, -10 %) ; C# : le programme multi (ses blocs sur `Parallel.For` : 3,40 s contre 2,76 s, les workers et le ramasse-miettes de .NET se partagent les mêmes cœurs) |
| fannkuchredux | `16 × BENCH_CPU` blocs de permutations pris un par un ; Tenor et Zig : le programme multi (les blocs dynamiques : 1,71 s contre 1,66 s en Tenor, 1,89 s contre 1,85 s en Zig) |
| fasta | Zig, Rust et Nim : le single avec, calculée à la compilation, une table qui donne pour chaque tirage possible (139 968) la lettre tirée ; C, Java, C#, Python et Tenor : la mise en forme du multi sur un pool, avec en Tenor l'alphabet en tableau de `struct Symbol` créé `new<aos>` (-4 % face à deux tableaux séparés ; `new<soa>` : +9 %), de même en C avec `struct Symbol` (-3,8 %, mais +8 % en Go et rien de net en C#, où il n'a pas été gardé) ; en C#, `RandomNext()` est inliné sur demande (`AggressiveInlining`, -3 %) ; Go : le programme multi. Paralléliser la version à table de Zig, Rust et Nim ne gagne rien : le générateur, séquentiel, fait 1,35 s des 1,50 s |
| knucleotide | deux découpages mesurés, le plus rapide gardé par langage. « Une tâche par k » : les 7 tâches (2 tables de fréquences, 5 motifs) prises une par une, les plus longues d'abord, chacune comptant sa table entière : gardé en Rust, Zig et Tenor. « Blocs » : les positions de chaque k coupées en `BENCH_CPU` blocs comptés chacun dans sa propre table, tous pris dans une même file, les plus longs d'abord, puis les tables de blocs de chaque k additionnées en une table complète, la plus grosse d'abord : gardé en C, C# et Python. Nim, Go et Java : le programme multi, aucun des deux ne le bat (une tâche par k : la table k = 18 comptée sur un seul thread, et en Go et Java trois grosses tables d'objets à la fois pour le ramasse-miettes, jusqu'à 1,7 fois le multi en Java). Chaque tâche écrit dans son propre tampon, affiché dans l'ordre |
| mandelbrot | `64 × BENCH_CPU` blocs de lignes pris un par un |
| regexredux | les 10 tâches (9 variantes, les remplacements) prises une par une, la tâche 0 d'abord |
| revcomp | les blocs de lignes du multi sur un pool en C (OpenMP), et sur un `multiprocessing.Pool` en Python (2,4 fois plus rapide que ses threads bloqués par le GIL, mais encore au-delà de 10 s) ; ailleurs le programme multi : trois séquences et un temps dominé par les entrées-sorties, un pool n'y gagne rien (mesuré en C# : 1,17 s contre 1,14 s ; en Java : 2,16 s contre 2,14 s) |
| spectralnorm | les produits matrice-vecteur sur un pool en C (OpenMP), Java, C# et Python ; Tenor : le programme multi (son pool : 1,21 s contre 1,17 s) ; en C#, `A(i, j)` est inliné sur demande (`AggressiveInlining`, -12 %) ; Rust, Go, Zig et Nim : le programme multi (pool persistant non codé, voir plus bas) |
| bignums | les `4 × r` calculs (4 par répétition, répétitions indépendantes) pris un par un ; les lignes de la dernière répétition sont affichées ; Go : le programme single (ses goroutines : 3,57 s contre 3,36 s, `math/big` alloue à chaque opération et le single occupe déjà les autres cœurs avec le ramasse-miettes) |
| jsonparse | les 10 analyses-parcours prises une par une ; les totaux de la dernière sont affichés ; en Zig, chaque thread analyse dans sa propre `ArenaAllocator`, vidée après chaque round sans rendre sa mémoire (`reset(.retain_capacity)`, -7,5 %) |
| jsonserialize | les 10 constructions-écritures prises une par une ; le générateur du document devient propre à chaque thread en C (`_Thread_local`), C# (`[ThreadStatic]`) et Java (un objet par document) ; en Zig, l'arène de construction est propre au thread et vidée après chaque round sans rendre sa mémoire, au lieu d'une arène neuve par round (-19,8 %) |
| zstd | les deux corpus générés d'abord, dans l'ordre (un seul générateur), puis les 4 couples (corpus, niveau) pris un par un, chacun avec ses contextes et ses tampons ; les lignes sont affichées dans l'ordre du single |
| nbody | disposition mémoire : `struct Body` dans le tableau en Tenor (-5 % ; `new<aos>` et `new<stack>` identiques, `new<soa>` 2,3 fois plus lent), structure de tableaux de `double` en Java (-9 %) ; C, Rust, Zig, Go, C# et Nim ont déjà des types valeur, et la structure de tableaux y a été essayée sans gain (Go et C# : dans le bruit ; Nim +5 %, C +28 %, Rust +73 %, Zig 2,1 fois plus lent : un struct laisse le compilateur traiter vx, vy, vz ensemble) ; Python a déjà `__slots__` : programme identique au single |
| pidigits | aucune : calcul séquentiel sur des entiers multiprécision, programme identique au single |
| threadring, virtualthreads | pas de tableau optimisé : ce sont déjà des benchmarks de concurrence |

Python utilise `multiprocessing.Pool` (processus créés par `fork`, qui héritent des données du
programme) : ses threads n'exécutent pas de code Python en même temps (GIL).

## Portages d'un langage à l'autre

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
| arène par thread vidée sans rendre sa mémoire | Zig binarytrees | Zig jsonparse, jsonserialize | -7,5 % (2,83 → 2,62 s), -19,8 % (1,83 → 1,47 s) |
| `multiprocessing.Pool` au lieu de threads | les autres programmes Python | Python revcomp | 2,4 fois plus rapide (72 → 30 s), encore au-delà de 10 s |

Essayés puis retirés :

| Portage | Vers | Résultat |
|---|---|---|
| alphabet de fasta en tableau de structs | Go, C# | Go +8,3 % ; C# -1,7 %, dans le bruit |
| `AggressiveInlining` sur `Code(byte)` de knucleotide | C# | -0,4 % : le JIT l'inlinait déjà |
| structure de tableaux de nbody (Java, -9 %) | C, Rust, Zig, Go, C#, Nim | Go -0,7 % et C# +0,5 % (bruit) ; Nim +5 %, C +28 %, Rust +73 %, Zig 2,1 fois plus lent : un struct laisse le compilateur traiter vx, vy, vz ensemble |
| `__slots__` (Python binarytrees, -13 %) sur `Gen` et `Walk` | Python jsonparse, jsonserialize | -0,2 % et -0,9 % : le temps est dans le module `json` en C |
| `sync.Pool` pour les nœuds, à défaut d'arène | Go binarytrees | +64 % (9,98 → 16,3 s) : chaque `Get` et `Put` coûte plus qu'une allocation du runtime, et le ramasse-miettes vide le pool à chaque cycle |
| `restrict` sur les boucles qui écrivent des `char` | C fasta, revcomp | +1,0 % et -0,5 % |
| threads virtuels (un par tâche) au lieu du pool fixe | Java, 12 programmes | de -4,8 % à +4,1 %, rien qui tienne à l'ordre inversé (au mieux -1,4 %) |
| `VirtualThread.spawn` et `TaskScope` au lieu de `Thread` et `ThreadPool` | Tenor, 12 programmes | aucun gain (zstd -2,4 %, puis -1,3 % à l'ordre inversé) ; fasta +16 %, knucleotide +30 %, revcomp +13 % |

Les threads légers ne gagnent rien ici : ces programmes ont autant de tâches de calcul que de
cœurs, alors qu'un thread léger sert quand des milliers de tâches attendent des entrées-sorties.

Non portés, avec la raison :

- **Paralléliser la version à table de fasta** (Zig, Rust, Nim) : le générateur, une chaîne de
  dépendances, fait seul 1,35 s des 1,50 s de Rust, et la recherche dans la table ne coûte que
  +0,6 %. Seul un saut en avant du générateur le paralléliserait, ce qui change l'algorithme.
- **La table de fasta calculée à la compilation** en C, Go, Java, C#, Tenor et Python : pas
  d'évaluation à la compilation capable de remplir la table, et la génération de code est exclue.
- **Le pool persistant** (des threads créés une fois et réutilisés, au lieu de threads créés
  puis détruits à chaque produit ou séquence) en spectralnorm (Rust, Zig, Nim, Go) et en revcomp
  (Rust, Zig, Nim, Go, Tenor) : environ 120 créations de thread pour une seconde de calcul en
  spectralnorm, 9 en revcomp ; gain attendu sous 1 %, non codé par décision.
- **L'arène réutilisée en Zig bignums** : les grands entiers sont réécrits en place et
  réalloués seulement quand ils grandissent ; gain attendu sous 1 %.
- **Les arènes** en Rust, Go, Java, C# et Python : aucune dans la bibliothèque standard. Java et
  C# en ont l'équivalent automatique : la jeune génération de leur ramasse-miettes alloue par
  incrément d'un pointeur dans une zone réutilisée.
- **Les régions de Tenor hors de binarytrees** : une région ne reçoit que les objets créés par
  `new<region(r)>`, pas ceux du parseur JSON de la bibliothèque standard.
- **`{.acyclic.}` ailleurs en Nim** : les autres types `ref` de ses programmes viennent de la
  bibliothèque standard (`JsonNode`).
- **Un hachage plus rapide pour Rust knucleotide** (`HashMap` hache avec SipHash) : il faudrait
  une fonction de hachage écrite à la main, interdite.
- **L'inlining forcé en C, Rust, Zig et Nim** : les binaires n'ont plus de symbole pour
  `A(i, j)` de spectralnorm, le compilateur l'a déjà inliné.
- **`@Align(CacheLine)` de Tenor contre le faux partage**, ou un bourrage équivalent ailleurs :
  les résultats par thread ne sont écrits qu'une fois par bloc.
- **La monomorphisation** : Rust, Zig, C#, Nim et Tenor ne boxent déjà pas ; Java ne peut
  éviter le boxing de `HashMap<Long, Integer>` qu'avec une table écrite à la main, interdite.
- **`new<soa>` de Tenor** : plus lent partout où il a été essayé (nbody 2,3 fois, fasta +9 %), à
  cause d'un bug du compilateur. Dès qu'un programme crée un tableau `new<soa>` d'un struct,
  chaque accès `t[i].f` teste à l'exécution la disposition du tableau, et LLVM ne sort ce test
  que des boucles simples. À reprendre quand le compilateur sera corrigé.

Tenor n'offre ni contrôle de l'inlining ni annotation d'aliasing.

Seule différence de style restante, sans effet mesurable : Rust mandelbrot distribue ses 192
blocs de lignes par un itérateur protégé par un `Mutex`, les autres langages par un compteur
atomique.
