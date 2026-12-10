/*
 * Virtual threads benchmark, C version: C has no green threads, so this program brings its own M:1
 * scheduler on Win32 fibers (one carrier thread, FIFO ready queue, binary heap of deadlines).
 * n fibers each yield 10 times, sleep 1 ms, then add their index to a sum; main waits for all.
 */
#include <windows.h>
#include <fcntl.h>
#include <io.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>

typedef struct Task {
    void *fiber;
    int64_t index;
    int64_t deadline;
} Task;

static void *scheduler;
static Task *current, *finished;
static Task **ready;
static size_t readyHead, readyTail, readyCap;
static Task **heap;
static size_t heapLen;
static int64_t sum, freq;

static int64_t now(void) {
    LARGE_INTEGER c;
    QueryPerformanceCounter(&c);
    return c.QuadPart;
}

static void push_ready(Task *t) {
    ready[readyTail++ % readyCap] = t;
}

static void heap_push(Task *t) {
    size_t i = heapLen++;
    heap[i] = t;
    while (i > 0) {
        size_t p = (i - 1) / 2;
        if (heap[p]->deadline <= heap[i]->deadline) break;
        Task *x = heap[p]; heap[p] = heap[i]; heap[i] = x;
        i = p;
    }
}

static Task *heap_pop(void) {
    Task *top = heap[0];
    heap[0] = heap[--heapLen];
    size_t i = 0;
    for (;;) {
        size_t l = 2 * i + 1, r = l + 1, m = i;
        if (l < heapLen && heap[l]->deadline < heap[m]->deadline) m = l;
        if (r < heapLen && heap[r]->deadline < heap[m]->deadline) m = r;
        if (m == i) break;
        Task *x = heap[m]; heap[m] = heap[i]; heap[i] = x;
        i = m;
    }
    return top;
}

static void yield_task(void) {
    push_ready(current);
    SwitchToFiber(scheduler);
}

static void sleep_task(int ms) {
    current->deadline = now() + freq * ms / 1000;
    heap_push(current);
    SwitchToFiber(scheduler);
}

static void WINAPI body(void *p) {
    Task *t = (Task *)p;
    for (int k = 0; k < 10; k++) yield_task();
    sleep_task(1);
    sum += t->index;
    finished = t;
    SwitchToFiber(scheduler);
}

int main(int argc, char **argv) {
    int n = argc > 1 ? atoi(argv[1]) : 100000;
    _setmode(_fileno(stdout), _O_BINARY);
    LARGE_INTEGER f;
    QueryPerformanceFrequency(&f);
    freq = f.QuadPart;
    scheduler = ConvertThreadToFiber(NULL);
    readyCap = (size_t)n + 1;
    ready = malloc(readyCap * sizeof *ready);
    heap = malloc((size_t)n * sizeof *heap);
    Task *tasks = calloc((size_t)n, sizeof *tasks);
    for (int i = 0; i < n; i++) {
        tasks[i].index = i;
        tasks[i].fiber = CreateFiberEx(4096, 65536, FIBER_FLAG_FLOAT_SWITCH, body, &tasks[i]);
        if (!tasks[i].fiber) { fprintf(stderr, "CreateFiberEx failed\n"); return 1; }
        push_ready(&tasks[i]);
    }
    int done = 0;
    while (done < n) {
        while (heapLen && heap[0]->deadline <= now()) push_ready(heap_pop());
        if (readyHead != readyTail) {
            current = ready[readyHead++ % readyCap];
            SwitchToFiber(current->fiber);
            if (finished) {
                DeleteFiber(finished->fiber);
                finished = NULL;
                done++;
            }
        } else if (heapLen) {
            int64_t wait = (heap[0]->deadline - now()) * 1000 / freq;
            Sleep(wait > 0 ? (DWORD)wait : 0);
        }
    }
    printf("virtual threads: %d, sum: %lld\n", n, (long long)sum);
    return 0;
}
