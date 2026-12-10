#include <stdint.h>

/* Reads the bytes during the call without keeping the address; sum modulo 2^32. */
uint32_t tenor_checksum(const uint8_t *data, uint64_t length) {
    uint32_t total = 0;
    for (uint64_t i = 0; i < length; i = i + 1) {
        total = total + data[i];
    }
    return total;
}

/* Writes 0, 1, 2... into the given range. */
void tenor_fill(uint8_t *data, uint64_t length) {
    for (uint64_t i = 0; i < length; i++) data[i] = (uint8_t)i;
}

int64_t tenor_product(int32_t a, int64_t b, double c) {
    return (int64_t)(a * b * c);
}
