//! Optimized table (see algos/OPT.md): the two corpora are generated first, in order (one
//! generator), then the four (corpus, level) round trips, each with contexts and buffers of its
//! own, are run by BENCH_CPU std::threads (thread::scope) from an atomic counter; the lines are
//! printed in the order of the single-thread program. Reference of examples/algos/zstd in Rust: the
//! same corpora and work as ZstdBench.tenor, with libzstd through zstd-sys (the binding used by the
//! zstd crate): contexts reused, one frame per corpus with its content size and checksum.
//! Arguments: corpus size in MiB (default 8), number of timed runs (default 10). Standard output:
//! corpus checksums and round trip checks (identical to the Tenor program); standard error: sizes,
//! ratios and best throughputs (MB = 10^6 bytes).

use std::io::Write;
use std::sync::atomic::{AtomicBool, AtomicUsize, Ordering};
use std::thread;
use std::time::Instant;
use zstd_sys::*;

struct Rng(u64);

impl Rng {
    /// Next 31 random bits (64-bit LCG of Knuth's MMIX, high bits).
    fn next(&mut self) -> u64 {
        self.0 = self.0.wrapping_mul(6364136223846793005).wrapping_add(1442695040888963407);
        self.0 >> 33
    }
}

const WORDS: [&str; 64] = [
    "the", "of", "and", "to", "in", "a", "is", "that", "for", "it", "as", "was", "with", "be", "by", "on", "not", "he",
    "this", "are", "or", "his", "from", "at", "which", "but", "have", "an", "had", "they", "you", "were", "their", "one",
    "all", "we", "can", "her", "has", "there", "been", "if", "more", "when", "will", "would", "who", "so", "no",
    "compression", "stream", "window", "literal", "sequence", "offset", "entropy", "table", "state", "decoder",
    "encoder", "frame", "block", "Huffman", "checksum",
];

fn text(rng: &mut Rng, size: usize) -> Vec<u8> {
    let mut out = vec![0u8; size];
    let (mut p, mut column, mut left) = (0usize, 0u64, 0u64);
    let mut capital = true;
    let mut digits = [0u8; 12];
    while p < size {
        if left == 0 {
            left = 4 + rng.next() % 16;
            capital = true;
        }
        let r = rng.next();
        let mut w: &[u8] = WORDS[(((r & 63) * ((r >> 6) & 63)) >> 6) as usize].as_bytes();
        let mut n = w.len();
        if (r >> 12) % 16 == 0 {
            let mut v = (r >> 16) % 100000;
            n = 0;
            loop {
                digits[n] = (48 + v % 10) as u8;
                n += 1;
                v /= 10;
                if v == 0 {
                    break;
                }
            }
            digits[..n].reverse();
            w = &digits[..n];
        }
        let mut i = 0;
        while i < n && p < size {
            let mut c = w[i];
            if i == 0 && capital && c >= 97 {
                c -= 32;
            }
            out[p] = c;
            p += 1;
            i += 1;
        }
        capital = false;
        column += n as u64;
        left -= 1;
        if left == 0 && p < size {
            out[p] = 46;
            p += 1;
            column += 1;
        }
        if p < size {
            if column >= 72 {
                out[p] = 10;
                column = 0;
            } else {
                out[p] = 32;
                column += 1;
            }
            p += 1;
        }
    }
    out
}

const TAGS: [&str; 16] = [
    "alpha", "beta", "gamma", "delta", "epsilon", "zeta", "eta", "theta", "iota", "kappa", "lambda", "mu", "nu", "xi",
    "omicron", "pi",
];

fn put(b: &mut [u8], p: usize, v: u64, n: usize) {
    for i in 0..n {
        b[p + i] = (v >> (8 * i)) as u8;
    }
}

fn binary(rng: &mut Rng, size: usize) -> Vec<u8> {
    let mut out = vec![0u8; size];
    let (mut time, mut value) = (1700000000u64, 1u64 << 31);
    for i in 0..size / 32 {
        let p = i * 32;
        let r = rng.next();
        time = time.wrapping_add(r % 1000);
        value = value.wrapping_add((r >> 10) % 201).wrapping_sub(100);
        put(&mut out, p, i as u64, 4);
        put(&mut out, p + 4, time, 4);
        put(&mut out, p + 8, value, 4);
        put(&mut out, p + 12, ((r >> 18) % 8) * 257, 2);
        put(&mut out, p + 14, 1u64 << ((r >> 21) % 4), 2);
        let tag = TAGS[((r >> 23) % 16) as usize].as_bytes();
        for (k, &c) in tag.iter().enumerate().take(8) {
            out[p + 16 + k] = c;
        }
        if (r >> 27) % 2 == 0 {
            put(&mut out, p + 24, rng.next(), 4);
            put(&mut out, p + 28, rng.next(), 4);
        }
    }
    out
}

fn fnv(b: &[u8]) -> u64 {
    let mut h = 0xCBF29CE484222325u64;
    for &x in b {
        h = (h ^ x as u64).wrapping_mul(0x100000001B3);
    }
    h
}

fn check(code: usize) -> usize {
    unsafe {
        if ZSTD_isError(code) != 0 {
            let name = std::ffi::CStr::from_ptr(ZSTD_getErrorName(code));
            panic!("zstd: {}", name.to_string_lossy());
        }
    }
    code
}

fn run(name: &str, data: &[u8], level: i32, runs: u64) -> bool {
    let size = data.len();
    let mut back = vec![0u8; size];
    unsafe {
        let cap = ZSTD_compressBound(size);
        let mut z = vec![0u8; cap];
        let d = ZSTD_createDCtx();
        let c = ZSTD_createCCtx();
        check(ZSTD_CCtx_setParameter(c, ZSTD_cParameter::ZSTD_c_compressionLevel, level));
        check(ZSTD_CCtx_setParameter(c, ZSTD_cParameter::ZSTD_c_checksumFlag, 1));
        let mut zn = check(ZSTD_compress2(c, z.as_mut_ptr().cast(), cap, data.as_ptr().cast(), size));
        let mut best_c = u128::MAX;
        for _ in 0..runs {
            let t0 = Instant::now();
            zn = check(ZSTD_compress2(c, z.as_mut_ptr().cast(), cap, data.as_ptr().cast(), size));
            best_c = best_c.min(t0.elapsed().as_nanos());
        }
        let mut n = check(ZSTD_decompressDCtx(d, back.as_mut_ptr().cast(), size, z.as_ptr().cast(), zn));
        let mut best_d = u128::MAX;
        for _ in 0..runs {
            let t0 = Instant::now();
            n = check(ZSTD_decompressDCtx(d, back.as_mut_ptr().cast(), size, z.as_ptr().cast(), zn));
            best_d = best_d.min(t0.elapsed().as_nanos());
        }
        let ok = n == size && back[..] == data[..];
        eprintln!(
            "rust {} level {}: {} -> {} bytes, ratio {:.3}, compress {:.1} MB/s, decompress {:.1} MB/s",
            name,
            level,
            size,
            zn,
            size as f64 / zn as f64,
            size as f64 * 1000.0 / best_c.max(1) as f64,
            size as f64 * 1000.0 / best_d.max(1) as f64
        );
        ZSTD_freeCCtx(c);
        ZSTD_freeDCtx(d);
        ok
    }
}

fn threads() -> usize {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map(|p| p.get()).unwrap_or(1))
}

fn main() {
    let args: Vec<String> = std::env::args().collect();
    let mib: usize = args.get(1).map_or(8, |s| s.parse().unwrap());
    let runs: u64 = args.get(2).map_or(10, |s| s.parse().unwrap());
    let size = mib * 1048576;
    let mut rng = Rng(0x9E3779B97F4A7C15);
    let t = text(&mut rng, size);
    let b = binary(&mut rng, size);
    let corpora: [(&str, &[u8]); 2] = [("text", &t), ("binary", &b)];
    let ok: Vec<AtomicBool> = (0..4).map(|_| AtomicBool::new(false)).collect();
    let next = AtomicUsize::new(0);
    thread::scope(|scope| {
        for _ in 0..threads() {
            scope.spawn(|| loop {
                let j = next.fetch_add(1, Ordering::Relaxed);
                if j >= 4 {
                    break;
                }
                let (name, data) = corpora[j / 2];
                ok[j].store(run(name, data, if j % 2 == 0 { 1 } else { 3 }, runs), Ordering::Relaxed);
            });
        }
    });
    let stdout = std::io::stdout();
    let mut out = stdout.lock();
    for (i, (name, data)) in corpora.iter().enumerate() {
        writeln!(out, "{}: {} bytes, fnv {:016x}", name, data.len(), fnv(data)).unwrap();
        for (l, level) in [1, 3].iter().enumerate() {
            let check = if ok[2 * i + l].load(Ordering::Relaxed) { "ok" } else { "FAILED" };
            writeln!(out, "  level {}: round trip {}", level, check).unwrap();
        }
    }
}
