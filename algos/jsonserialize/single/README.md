# jsonserialize : algorithme du tableau single

Tous les programmes du tableau single de jsonserialize suivent **exactement** l'algorithme naïf
ci-dessous. Un nouveau programme de `single/` doit s'y conformer.

Programme de référence : `c/main.c` (label `c-single`).

## Algorithme

```
répéter 10 fois :
    arbre = construire(n)                          -- arbre générique de la bibliothèque
    texte = écrire(arbre)                          -- forme compacte UTF-8
afficher "bytes={octets du dernier texte} crc32={CRC-32 IEEE du dernier texte}"
```

Le document de n enregistrements est le même dans tous les langages :

```
{"count": n, "records": [record(0), …, record(n-1)]}
record(i) = {"active": r % 2 == 0, "big": (r % 1000000007) * 1000, "id": i,
             "name": "user-" + r % 1000000, "nested": {"depth": {"value": i % 1000}},
             "note": i % 16 == 0 ? "line\n\"quoted\"\\end" : "note " + i,
             "scores": [(2 * (r % 200000) + 1) / 4.0, quatre fois],
             "tags": ["t" + r % 50, (r % 4) fois]}
```

Chaque r est un nouveau tirage, dans l'ordre d'écriture, du générateur
`état = état × 6364136223846793005 + 1442695040888963407` (mod 2^64, état initial 42),
`r = état >> 33`. Les membres sont insérés dans l'ordre alphabétique et les fractions ne sont
jamais entières : toutes les bibliothèques écrivent le même texte compact.

Arguments : `n` en premier argument (1000 si absent). Le tableau single utilise la taille de
`bench-sizes.txt` (25 000).

## Règles

- **La bibliothèque JSON standard du langage, sous forme d'arbre générique** (pas de types
  dédiés ni de sérialisation dirigée par des structures) : `tenor.json` en Tenor, `std.json.Value`
  en Zig, `encoding/json` vers `any` en Go, `System.Text.Json.Nodes` en C#, `std/json` en Nim, le
  module `json` en Python. Les langages sans JSON standard utilisent la bibliothèque la plus
  courante : yyjson 0.10.0 en C (sources dans `jsonparse/single/c/include`), `serde_json::Value`
  (avec `preserve_order`) en Rust, les arbres Jackson (`JsonNode`) en Java.
- **Un seul thread.** Pas de pool de threads, pas de `BENCH_CPU`.
- **Le CRC-32 de la bibliothèque standard** quand elle en a un (`hash/crc32`, `java.util.zip`,
  `zlib`, `std.hash.Crc32`, `tenor.util.zip.CRC32`), sinon une boucle sur une table de 256 entrées.
- **Interdit** : l'écriture directe du texte sans arbre, les sérialiseurs générés à la compilation,
  la réutilisation de l'arbre ou du texte d'un tour au suivant.
- La sortie doit être identique à `expected.txt` et à celle de `c-single`
  (`make check ALGO=jsonserialize`).

## Programmes conformes

| Label | Dossier |
|---|---|
| `c-single` | `c/` (main.c) |
| `rust-single` | `rust/` (src/main.rs) |
| `zig-single` | `zig/` (main.zig) |
| `tenor-single` | `tenor/` (JsonSerialize.tenor) |
| `go-single` | `go/` (main.go) |
| `java-single` | `java/` (JsonSerializeSingle.java) |
| `csharp-single` | `csharp/` (Program.cs) |
| `nim-single` | `nim/` (main.nim) |
| `python-single` | `python/` (main.py) |
