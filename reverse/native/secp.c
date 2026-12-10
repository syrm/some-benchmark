/*
 * Native bridge to libsecp256k1 (bitcoin-core/secp256k1), the hardware-accelerated secp256k1
 * library: optimized assembly field/scalar arithmetic, precomputed generator table, GLV endomorphism.
 *
 * Build dependency: the headers and library of libsecp256k1 must be reachable by the C compiler.
 * On MSYS2/MinGW:  pacman -S mingw-w64-x86_64-libsecp256k1
 * The example is then linked against the installed archive (see examples/reverse/README.md).
 */
#include <stdint.h>
#include <stddef.h>
#include <secp256k1.h>

/* Shared context, created once by tenor_secp_init before the worker threads start. It is only read
 * by tenor_derive_pubkey / tenor_decompress, which libsecp256k1 guarantees to be thread-safe. */
static secp256k1_context *g_ctx = NULL;

/* Returns 1 once the shared context exists, 0 on allocation failure. */
uint32_t tenor_secp_init(void) {
    if (g_ctx == NULL) {
        g_ctx = secp256k1_context_create(SECP256K1_CONTEXT_SIGN);
    }
    return g_ctx != NULL ? 1u : 0u;
}

/* seckey: 32 bytes read-only; out: 65 bytes write-only (0x04 || X || Y).
 * Returns 1 on success, 0 if the scalar is not a valid secret key (caller retries). */
uint32_t tenor_derive_pubkey(const uint8_t *seckey, uint64_t seckey_len,
                             uint8_t *out, uint64_t out_len) {
    secp256k1_pubkey pubkey;
    size_t length = 65;
    if (g_ctx == NULL || seckey_len != 32 || out_len != 65) {
        return 0u;
    }
    if (!secp256k1_ec_pubkey_create(g_ctx, &pubkey, seckey)) {
        return 0u;
    }
    secp256k1_ec_pubkey_serialize(g_ctx, out, &length, &pubkey, SECP256K1_EC_UNCOMPRESSED);
    return length == 65 ? 1u : 0u;
}

/* compressed: 33 bytes read-only (0x02/0x03 || X); out: 65 bytes write-only.
 * Returns 1 on success, 0 if the point does not parse. */
uint32_t tenor_decompress(const uint8_t *compressed, uint64_t compressed_len,
                          uint8_t *out, uint64_t out_len) {
    secp256k1_pubkey pubkey;
    size_t length = 65;
    if (g_ctx == NULL || out_len != 65) {
        return 0u;
    }
    if (!secp256k1_ec_pubkey_parse(g_ctx, &pubkey, compressed, (size_t) compressed_len)) {
        return 0u;
    }
    secp256k1_ec_pubkey_serialize(g_ctx, out, &length, &pubkey, SECP256K1_EC_UNCOMPRESSED);
    return length == 65 ? 1u : 0u;
}
