// bignums, optimized table (see algos/OPT.md): the single-thread algorithm, with the 4r
// computations (four per round, every round independent) run by BENCH_CPU std::threads
// (thread::scope) taking them from an atomic counter; the lines of the last round are printed. As
// in the single-thread table: 6000!, fib(100000), sqrt(2) and e to 1000 decimals on multiprecision
// integers (Newton and a fixed-point series), each converted to decimal text, the whole repeated r
// times, with the multiprecision integers of the num-bigint crate (BigUint): Rust has none in its
// standard library.

use std::sync::atomic::{AtomicUsize, Ordering};
use std::sync::Mutex;
use std::thread;
use num_bigint::BigUint;
use num_traits::One;

fn decimals(name: &str, t: &str) -> String {
    format!("{}: {}.{} ... {}", name, &t[..1], &t[1..11], &t[t.len() - 20..])
}

fn factorial() -> String {
    let mut f = BigUint::one();
    for k in 2..=6000u32 {
        f *= k;
    }
    let t = f.to_string();
    let sum: u64 = t.bytes().map(|c| (c - b'0') as u64).sum();
    format!("6000!: {} digits, sum {}", t.len(), sum)
}

fn fibonacci() -> String {
    let mut a = BigUint::from(0u32);
    let mut b = BigUint::one();
    for _ in 0..100000 {
        let c = &a + &b;
        a = b;
        b = c;
    }
    let t = a.to_string();
    format!("fib(100000): {} digits, last {}", t.len(), &t[t.len() - 20..])
}

fn sqrt2() -> String {
    let s = BigUint::from(10u32).pow(2000) * 2u32;
    let mut x = BigUint::from(10u32).pow(999) * 14u32;
    for _ in 0..12 {
        x = (&x + &s / &x) / 2u32;
    }
    decimals("sqrt(2)", &x.to_string())
}

fn euler() -> String {
    let one = BigUint::from(10u32).pow(1010);
    let mut term = one.clone();
    let mut e = one;
    for k in 1..460u32 {
        term /= k;
        e += &term;
    }
    e /= BigUint::from(10u32).pow(10);
    decimals("e", &e.to_string())
}

fn threads() -> usize {
    std::env::var("BENCH_CPU").ok().and_then(|s| s.parse().ok()).filter(|&t| t > 0)
        .unwrap_or_else(|| thread::available_parallelism().map(|p| p.get()).unwrap_or(1))
}

fn main() {
    let r: usize = std::env::args().nth(1).and_then(|s| s.parse().ok()).unwrap_or(1);
    let jobs: [fn() -> String; 4] = [factorial, fibonacci, sqrt2, euler];
    let lines: Vec<Mutex<String>> = (0..4).map(|_| Mutex::new(String::new())).collect();
    let next = AtomicUsize::new(0);
    thread::scope(|scope| {
        for _ in 0..threads() {
            scope.spawn(|| loop {
                let j = next.fetch_add(1, Ordering::Relaxed);
                if j >= 4 * r {
                    break;
                }
                let line = jobs[j % 4]();
                if j / 4 == r - 1 {
                    *lines[j % 4].lock().unwrap() = line;
                }
            });
        }
    });
    let lines: Vec<String> = lines.into_iter().map(|l| l.into_inner().unwrap()).collect();
    for line in lines {
        println!("{}", line);
    }
}
