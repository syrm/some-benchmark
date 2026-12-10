/* Binary trees with pool allocation (the technique of the fastest Benchmarks Game C programs,
 * which use APR pools): each tree is allocated in a pool of large blocks; clearing the pool
 * releases the whole tree at once and keeps the blocks for the next tree. Single-threaded. */
#include <stdio.h>
#include <stdlib.h>
typedef struct Node { struct Node *l, *r; } Node;
typedef struct Block { struct Block *next; } Block;
typedef struct Pool { Block *first, *block; char *cur, *end; } Pool;
#define BLOCK_BYTES (1 << 16)
static void next_block(Pool *p) {
    Block *b = p->block ? p->block->next : p->first;
    if (!b) {
        b = malloc(BLOCK_BYTES);
        b->next = NULL;
        if (p->block) p->block->next = b; else p->first = b;
    }
    p->block = b;
    p->cur = (char *)b + sizeof(Node);
    p->end = (char *)b + BLOCK_BYTES / sizeof(Node) * sizeof(Node);
}
static Node *alloc_node(Pool *p) {
    if (p->cur == p->end) next_block(p);
    Node *n = (Node *)p->cur;
    p->cur += sizeof(Node);
    return n;
}
static void pool_clear(Pool *p) { p->block = NULL; p->cur = p->end = NULL; }
static void pool_free(Pool *p) {
    while (p->first) { Block *b = p->first; p->first = b->next; free(b); }
    pool_clear(p);
}
static Node *make(Pool *p, int d) {
    Node *n = alloc_node(p);
    if (d > 0) { n->l = make(p, d - 1); n->r = make(p, d - 1); } else { n->l = n->r = NULL; }
    return n;
}
static long check(const Node *n) { return 1 + (n->l ? check(n->l) + check(n->r) : 0); }
int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 21, minD = 4, maxD = n < minD + 2 ? minD + 2 : n, stretch = maxD + 1;
    Pool sp = {0}, lp = {0}, tp = {0};
    Node *s = make(&sp, stretch);
    printf("stretch tree of depth %d\t check: %ld\n", stretch, check(s));
    pool_free(&sp);
    Node *ll = make(&lp, maxD);
    for (int d = minD; d <= maxD; d += 2) {
        long it = 1L << (maxD - d + minD), c = 0;
        for (long i = 0; i < it; i++) { Node *t = make(&tp, d); c += check(t); pool_clear(&tp); }
        printf("%ld\t trees of depth %d\t check: %ld\n", it, d, c);
    }
    printf("long lived tree of depth %d\t check: %ld\n", maxD, check(ll));
    pool_free(&lp);
    pool_free(&tp);
    return 0;
}
