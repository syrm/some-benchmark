# Virtual threads benchmark, Python version: asyncio tasks (one event loop; Python has no virtual threads).
# n tasks each yield 10 times, sleep 1 ms, then add their index to a sum; main awaits them all.
import asyncio
import sys


async def work(index, acc):
    for _ in range(10):
        await asyncio.sleep(0)
    await asyncio.sleep(0.001)
    acc[0] += index


async def main(n):
    acc = [0]
    await asyncio.gather(*(work(i, acc) for i in range(n)))
    print(f"virtual threads: {n}, sum: {acc[0]}")


if __name__ == "__main__":
    asyncio.run(main(int(sys.argv[1]) if len(sys.argv) > 1 else 100000))
