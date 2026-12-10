# reverse — secp256k1 keypair throughput (native, hardware-accelerated)

A Tenor port of a Java program that generated secp256k1 keypairs across several threads. The original
compared each generated public key against a set loaded from CSV files and, on a match, wrote out the
corresponding private key. That search is deliberately **not** ported: inverting secp256k1 (recovering
a private key from a public key) means covering a 2²⁵⁶ key space, which is computationally infeasible
no matter how fast the derivation runs. What remains is the part worth measuring — how fast the machine
derives public keys — kept as a benchmark of native crypto interop plus multithreading.

## What it exercises

- **Native, hardware-accelerated crypto**: `bitcoin-core/libsecp256k1`, whose field and scalar
  arithmetic is hand-written assembly, with a precomputed generator table and the GLV endomorphism —
  the fastest secp256k1 implementation available. Bound through `native/bindings.txt` and
  `native/secp.c` (see `Secp256k1.tenor`).
- **Native buffers / `Span`**: each worker reuses one 32-byte secret region and one 65-byte public
  region, so the hot loop allocates nothing; the scalar bytes come from `SecureRandom`.
- **Multithreading**: N worker threads, a shared `AtomicInt64` count, timing via `System.nanoTime`.

## Dependency

`native/secp.c` needs the libsecp256k1 headers and library. On MSYS2/MinGW:

```bash
pacman -S mingw-w64-x86_64-libsecp256k1
```

## Build and run

The example links against the installed libsecp256k1 archive, passed as a second `--native-lib`
(adjust the path to your toolchain):

```bash
sh tools/tenorc.sh -o reverse.exe \
  --native-binding examples/reverse/native/bindings.txt \
  --native-lib examples/reverse/native/secp.c \
  --native-lib /mingw64/lib/libsecp256k1.a \
  examples/reverse/src
./reverse.exe 8 1000000
```

Arguments are `[threads] [keys-per-thread]` (defaults `4 50000`).

## Output

Standard output is deterministic — a fixed check of the generator point G (the public key of the
scalar `1`) followed by the total number of keypairs:

```
G = 0479be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798483ada7726a3c4655da4fbfc0e1108a8fd17b448a68554199c47d08ffb10d4b8
8 threads x 1000000 = 8000000 keypairs
```

The measured rate (`keys/s`) is written to standard error, as the other benchmark examples do.

## Note on the automated example suite

`ExampleTest` links only `native/*.c` and never an external library, so it cannot build an example
that depends on libsecp256k1. This example is therefore built and run manually with the command above
rather than through `expected.txt`. The Tenor sources, the native binding and the `Span` marshalling
were verified end-to-end against a drop-in OpenSSL `libcrypto` backend exposing the same three symbols;
the `G` line above is that verified output. (libcrypto can be substituted for libsecp256k1 by providing
a `secp.c` over the OpenSSL EC API and linking `-lcrypto`, at a large cost in throughput.)
