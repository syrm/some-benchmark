# Benchmarks des exemples

Chaque dossier d'algorithme (`fasta/`, `nbody/`, …) contient la version Tenor (`src/`, et ses
variantes `src-xxx/`) et des implémentations de référence dans d'autres langages
(`reference/` pour C, `reference-rust/`, `reference-zig/`, `reference-nim/`, `reference-go/`,
`reference-java/`, `reference-csharp/`, `reference-python/`). Le `Makefile` et `bench.sh` les
compilent toutes avec les options les plus rapides, vérifient leur sortie et les mesurent avec
hyperfine. `make report` rassemble les résultats dans une page HTML autonome.

## Démarrage rapide

```sh
make -j8 build              # compile tout
make check ALGO=fasta       # vérifie la sortie de chaque programme
make bench ALGO=fasta       # mesure tous les programmes de fasta
make report                 # écrit report.html à partir des derniers résultats
```

Pour mesurer tous les algorithmes puis produire le rapport :

```sh
for a in $(make list); do make bench ALGO=$a; done
make report
```

## Prérequis

Il n'est pas nécessaire d'avoir tous les langages : un compilateur absent fait seulement ignorer
ses implémentations (`skip`), et un programme qui ne compile pas est signalé sans arrêter le
reste.

| Outil | Rôle | Versions utilisées |
|---|---|---|
| `tenorc` | Tenor (`TENORC=/chemin/tenorc` pour en choisir un autre) | SDK dans `/opt/tenor-sdk` |
| `hyperfine` | mesures (`make bench`) | 2.0 |
| `taskset` (util-linux), `lscpu` | épinglage des threads (`BENCH_CPU`) | |
| `clang` avec OpenMP | C | 23 |
| `cargo` / `rustc` | Rust | 1.97 |
| `zig` | Zig | 0.17 |
| `nim` | Nim | 2.4 |
| `go` | Go | 1.27 |
| `javac` / `java`, `mvn` | Java (Maven pour les dépendances) | 27, Maven 3.10 |
| `dotnet` | C# | non testé ici |
| `python3` | Python | 3.14 |

Bibliothèques C utilisées par certains programmes : `libomp`, `pcre2` (regexredux), `gmp`
(pidigits), `apr` (binarytrees, via `pkg-config`), `zstd`. Rust, Go et Java téléchargent leurs
dépendances (crates, modules Go, artefacts Maven) au premier build : il faut un accès réseau ou
des caches déjà remplis.

## Compiler

```sh
make build                  # tous les algorithmes
make -j8 build              # plusieurs algorithmes en parallèle
make build ALGO=fasta       # un seul
make list                   # liste des algorithmes
make clean                  # supprime les dossiers */bin/
```

Chaque programme compilé va dans `ALGO/bin/LABEL`, avec `LABEL.run` (sa ligne de commande) et
`LABEL.log` (la sortie du compilateur, à lire en cas d'échec). Le label est le langage suivi du
numéro de la version : `tenor`, `tenor-threads-jump`, `c-3`, `rust-jump`, `zig-1`…

Options de compilation appliquées :

- **Tenor** : `--backend=llvm --opt-level=2 --target-cpu=native --codegen-units=1` (un label par
  dossier `src*`).
- **C** : les fichiers `.build` du Benchmarks Game adaptés à Linux, avec `-march=native` et
  `-ffp-contract=off` (sinon les FMA changent la sortie de mandelbrot) ; sans `.build` :
  `clang -O3 -march=native -fopenmp -pthread`.
- **Rust** : `--release`, LTO complète, `codegen-units=1`, `-C target-cpu=native`.
- **Zig** : `-O ReleaseFast -mcpu=native`.
- **Nim** : `-d:danger --opt:speed --threads:on`, `-march=native`, LTO.
- **Go** : `GOAMD64=v3`.
- **Java** : `javac`, lancé avec les options de `JAVA_OPTS`.
- **Python** : lancé avec `python3 -I` et la méthode `fork` de `multiprocessing`.

## Vérifier les sorties

```sh
make check ALGO=fasta
```

Lance chaque programme avec `args.txt` (et `input.txt` sur l'entrée standard s'il existe) et
compare sa sortie à `expected.txt` (ou `expected.bin`), en ignorant les fins de ligne Windows.

## Mesurer

```sh
make bench ALGO=fasta
make bench-native ALGO=fasta                 # seulement tenor, c, rust, zig, nim
make bench ALGO=fasta LANGS='tenor rust'     # seulement ces langages
make bench ALGO=fasta FILTER='^(tenor|rust-7)$'
make bench ALGO=fasta ARGS=10000000          # autre taille
make bench ALGO=fasta HYPERFINE_OPTS='--runs 20'
```

Chaque algorithme est mesuré en **deux tableaux** :

- **multi** : tous les programmes multi-thread, à une taille où le plus rapide dure au moins
  50 ms environ ;
- **single** : seulement les versions réellement mono-thread, à une taille plus petite pour
  qu'elles restent sous 5 s.

Les tailles et la liste des programmes mono-thread sont dans `bench-sizes.txt`
(`algo | taille multi | taille single | labels mono-thread`). `-` veut dire pas de tableau
single, `all` un seul tableau pour tous les programmes (algorithmes mono-thread par nature ou de
concurrence), `none` aucun argument. Un label qui finit par `-single` est toujours mono-thread.

Avant les mesures, chaque programme est lancé une fois : ceux qui échouent ou dépassent
`MAX_TIME` (5 s par défaut) sont écartés du tableau et listés comme « left out ». Ensuite,
hyperfine fait une exécution d'échauffement puis les mesures, sortie vers `/dev/null`.
Les résultats vont dans `ALGO/bin/results-multi-cpu8.{md,json}` et
`results-single-cpu8.{md,json}` (`results-cpu8.*` pour un tableau unique).

Variables utiles :

| Variable | Effet |
|---|---|
| `ARGS` | taille du tableau multi (knucleotide, regexredux, revcomp : taille de l'entrée fasta) |
| `ARGS_SINGLE` | taille du tableau single |
| `TABLE=multi` ou `single` | un seul des deux tableaux |
| `MAX_TIME` | limite en secondes du lancement d'essai (5 par défaut) |
| `LANGS`, `FILTER` | langages, ou expression régulière sur les labels |
| `HYPERFINE_OPTS` | options passées à hyperfine |
| `JAVA_OPTS` | options de la JVM |

### Nombre de threads : `BENCH_CPU`

Par défaut, `BENCH_CPU=8` : chaque programme multi-thread utilise 8 threads, et tous les
programmes sont épinglés sur 8 cœurs physiques (un CPU logique par cœur, le cœur 0 laissé au
système quand c'est possible). Les programmes lisent `BENCH_CPU` à la place de leur nombre de
processeurs, et les runtimes reçoivent la même valeur (`OMP_NUM_THREADS`, `RAYON_NUM_THREADS`,
`GOMAXPROCS`, `TOKIO_WORKER_THREADS`, `DOTNET_PROCESSOR_COUNT`, `-XX:ActiveProcessorCount`).

```sh
make bench ALGO=fasta BENCH_CPU=4    # 4 threads sur 4 cœurs, résultats dans *-cpu4.*
make bench ALGO=fasta BENCH_CPU=     # pas de limite : tous les processeurs
make bench ALGO=fasta BENCH_PIN=0    # 8 threads, sans épinglage
```

### Piles des threads virtuels Tenor : `TENOR_VT_STACK_RESERVE`

`bench.sh` lance les programmes avec `TENOR_VT_STACK_RESERVE=512K` (le minimum accepté par le
runtime, au lieu de 1M par défaut). Le runtime rend résidente une grande partie de la pile de
chaque thread virtuel, même s'il ne fait que dormir : la mémoire de threadring et de
virtualthreads est proportionnelle à cette réserve (deux fois moins à 512K, sans perte de
vitesse). C'est un réglage du runtime, comme `GOMAXPROCS` pour Go ; pour mesurer avec le défaut
du runtime :

```sh
make bench ALGO=threadring TENOR_VT_STACK_RESERVE=1M
```

### Recalibrer les tailles

```sh
make calibrate              # tous les algorithmes
make calibrate ALGO=fasta   # un seul
```

Pour chaque tableau (multi et single) de chaque algorithme, essaie des tailles croissantes et
retient la plus petite où le programme le plus rapide dure au moins 60 ms ; un programme qui
dépasse 5 s n'est plus essayé aux tailles suivantes. Met ensuite à jour `bench-sizes.txt` (la
colonne des labels mono-thread est conservée). La calibration utilise toujours tous les
processeurs, quel que soit `BENCH_CPU`. À refaire sur une autre machine, ou après
avoir ajouté un programme beaucoup plus rapide.

## Rapport

```sh
make report                 # résultats de BENCH_CPU=8 (le défaut)
make report BENCH_CPU=4     # résultats d'un bench lancé avec BENCH_CPU=4
```

Écrit `report.html` : une ligne par algorithme, une colonne par langage, chaque cellule montrant
le meilleur programme du langage, coloré selon son rang (1er, 2e, 3e, dernier). Une ligne avec
moins de 3 langages n'est pas classée (grisée) et ne compte pas dans le podium. La page permet
de passer du tableau multi au tableau single, et du temps réel au temps CPU ou à la mémoire ;
cliquer une ligne affiche tous ses programmes. Le fichier est autonome (CSS, script et données
intégrés, aucune ressource externe) : il peut être envoyé ou ouvert hors ligne. Il est produit
par `report.py` à partir de `report.template.html`.

Le numéro de version affiché est la constante `VERSION` en haut de `report.py`.

**Notes.** `report-notes.txt` contient des remarques sur certains programmes, une par ligne
(`algo label: texte`, par exemple `zstd java: …`). La cellule du programme porte alors un « † »
avec la note en infobulle, ainsi que son nom dans le détail de la ligne.

**Options et code source.** Survoler le nom d'un langage affiche ses options de compilation
(celles de la plupart de ses programmes, puis celles de certains seulement) et l'environnement
d'exécution donné par `bench.sh` (`BENCH_CPU`, `OMP_NUM_THREADS`, `GOMAXPROCS`,
`TENOR_VT_STACK_RESERVE`, épinglage…). Elles viennent des fichiers `bin/LABEL.cmd` (commande de
compilation, écrite par `make build`) et `bin/results*.env` (écrit par `make bench`). Dans le
détail d'une ligne, chaque programme a un bouton « Code » vers sa source
sur le dépôt distant `origin` : au commit (ou à la branche) courant pour les derniers résultats,
au tag choisi pour une ancienne version.

**Versions précédentes.** `make report` lit aussi, pour chaque tag git de la forme `x.y` (ou
`vx.y`), le `report.html` tel qu'il était commité à ce tag, et intègre ses données dans la
page : le sélecteur de version, en haut, permet alors de passer des derniers résultats au
rapport de n'importe lequel de ces tags (le plus récent en premier). Le fichier reste autonome. Pour figer une version :

```sh
make report
git add report.html && git commit -m "Rapport 1.1"
git tag v1.1                  # x.y : nouveaux résultats, proposés dans le sélecteur
```

Les tags `x.y.z` (par exemple `v1.1.1`) marquent des changements du rapport lui-même, pas des
algorithmes : ils ne sont pas proposés dans le sélecteur.

Pour un tag dont le rapport ne contient pas encore les options de compilation (`v1.0`), `make
report` les reconstitue à partir du code du tag : il rejoue son `bench.sh` sur une copie de ses
fichiers, en notant chaque commande de compilation au lieu de l'exécuter, avec les variables de
son `Makefile`.

Les tags dont le commit ne contient pas de `report.html` sont ignorés ; sans tag, le sélecteur
n'apparaît pas.

## Ajouter une implémentation

Il suffit de déposer les sources au bon endroit, `make build ALGO=x` les prend en compte :

- **Tenor** : un dossier `src-nom/` → label `tenor-nom` ;
- **C** : `reference/x-clang-N.c`, avec un `x-clang-N.build` facultatif → `c-N` (`c-N-single`
  si le fichier, compilé sans `.build`, n'utilise pas de threads) ;
- **Rust** : un crate `reference-rust/x-rust-N/` → `rust-N` ;
- **Zig** : `reference-zig/x-zig-N.zig` (et `.libs`) → `zig-N` ;
- **Nim** : `reference-nim/x_nim_N.nim` (et `.nimflags`) → `nim-N` ;
- **Go**, **Java**, **C#**, **Python** : sur le même modèle dans leur dossier `reference-*`
  (`.maven` pour les dépendances Java).

Un programme multi-thread doit lire `BENCH_CPU` pour son nombre de threads. Un programme
mono-thread doit être ajouté à la dernière colonne de `bench-sizes.txt` (ou avoir un label en
`-single`) pour aller dans le tableau single. Pensez ensuite à `make check ALGO=x`.
