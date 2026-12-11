# Thread ring, Python version: 503 asyncio tasks linked by bounded queues (capacity 1) pass a token n times;
# the task that receives 0 is written.
import asyncio
import sys

RING = 503


async def link(ident, inp, out, done):
    while True:
        t = await inp.get()
        if t == 0:
            if not done.done():
                done.set_result(ident)
            return
        await out.put(t - 1)


async def main(n):
    queues = [asyncio.Queue(maxsize=1) for _ in range(RING)]
    done = asyncio.get_running_loop().create_future()
    tasks = [asyncio.create_task(link(i + 1, queues[i], queues[(i + 1) % RING], done)) for i in range(RING)]
    await queues[0].put(n)
    print(await done)
    for t in tasks:
        t.cancel()


if __name__ == "__main__":
    asyncio.run(main(int(sys.argv[1]) if len(sys.argv) > 1 else 5000000))
