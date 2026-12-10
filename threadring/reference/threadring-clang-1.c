/*
 * Thread ring, C version: C has no green threads; 503 Win32 fibers on one thread hand the token directly to
 * the next fiber (no queue: the cheapest possible hop). The fiber that receives 0 is written.
 */
#include <windows.h>
#include <fcntl.h>
#include <io.h>
#include <stdio.h>
#include <stdlib.h>

#define RING 503

static void *fibers[RING];
static void *mainFiber;
static int token, winner;

static void WINAPI link_body(void *p) {
    int id = (int)(intptr_t)p;
    for (;;) {
        if (token == 0) {
            winner = id + 1;
            SwitchToFiber(mainFiber);
        }
        token--;
        SwitchToFiber(fibers[(id + 1) % RING]);
    }
}

int main(int argc, char **argv) {
    _setmode(_fileno(stdout), _O_BINARY);
    token = argc > 1 ? atoi(argv[1]) : 5000000;
    mainFiber = ConvertThreadToFiber(NULL);
    for (int i = 0; i < RING; i++) {
        fibers[i] = CreateFiberEx(4096, 65536, 0, link_body, (void *)(intptr_t)i);
        if (!fibers[i]) { fprintf(stderr, "CreateFiberEx failed\n"); return 1; }
    }
    SwitchToFiber(fibers[0]);
    printf("%d\n", winner);
    return 0;
}
